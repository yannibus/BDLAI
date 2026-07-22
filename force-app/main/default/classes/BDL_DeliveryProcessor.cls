public with sharing class BDL_DeliveryProcessor {
    private static final String PROMPT_TEMPLATE = 'DeliveryNote';
    private static final String INPUT_PARAM = 'Input:DeliveryDoc';

    @AuraEnabled
    public static Id uploadDocument(String fileName, String base64Data) {
        if (String.isBlank(fileName) || String.isBlank(base64Data)) {
            throw new AuraHandledException('File name and data are required.');
        }
        ContentVersion cv = new ContentVersion();
        cv.Title = fileName;
        cv.PathOnClient = fileName;
        cv.VersionData = EncodingUtil.base64Decode(base64Data);
        cv.Origin = 'H';
        insert cv;
        return [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id LIMIT 1].ContentDocumentId;
    }

    @AuraEnabled(cacheable=false)
    public static DeliveryResult processDocument(Id contentDocumentId) {
        DeliveryResult result = new DeliveryResult();
        result.contentDocumentId = contentDocumentId;
        try {
            ContentDocument doc = [SELECT Id, Title FROM ContentDocument WHERE Id = :contentDocumentId LIMIT 1];
            result.title = doc.Title;
            String raw = invokePromptTemplate(doc);
            result.rawResponse = raw;
            BDL_PromptJsonParser.ParsedDelivery p = BDL_PromptJsonParser.parseOne(raw);
            result.companyName = p.companyName;
            result.siret = p.siret;
            result.siteName = p.siteName;
            result.street = p.street;
            result.postalCode = p.postalCode;
            result.city = p.city;
            result.country = p.country;
            result.siteContact = p.siteContact;
            result.phone = p.phone;

            // Garde-fou : si le modèle n'a rien extrait d'exploitable (société ET adresse
            // vides), ne pas laisser passer en 'ready' — sinon on crée un Account "Unknown"
            // et un point "Point de livraison" fantômes. On remonte l'erreur pour le retry.
            Boolean hasCompany = String.isNotBlank(p.companyName);
            Boolean hasAddress =
                String.isNotBlank(p.street) ||
                String.isNotBlank(p.postalCode) ||
                String.isNotBlank(p.city);
            if (String.isNotBlank(p.errorMessage)) {
                result.status = 'error';
                result.errorMessage = p.errorMessage;
            } else if (!hasCompany && !hasAddress) {
                result.status = 'error';
                result.errorMessage = System.Label.BDL_Error_AnalysisFailed;
            } else {
                result.status = 'ready';
            }
        } catch (Exception e) {
            result.status = 'error';
            result.errorMessage = e.getMessage();
            System.debug(LoggingLevel.ERROR, 'BDL_DeliveryProcessor.processDocument failed: ' + e);
        }
        return result;
    }

    @AuraEnabled
    public static DeliveryCreateResult processDelivery(String inputJson) {
        DeliveryCreateResult res = new DeliveryCreateResult();

        // On reçoit un JSON (String) plutôt qu'un type Apex complexe : la
        // désérialisation Aura des inner-class en paramètre LWC est fragile et
        // livrait un objet vide. JSON.deserialize est déterministe et fiable.
        System.debug(LoggingLevel.INFO, 'BDL processDelivery inputJson=' + inputJson);
        DeliveryInput input;
        try {
            input = (DeliveryInput) JSON.deserialize(inputJson, DeliveryInput.class);
        } catch (Exception e) {
            throw new AuraHandledException(System.Label.BDL_Error_AnalysisFailed);
        }

        // Garde-fou : on ne crée jamais un compte "Unknown". Sans raison sociale
        // exploitable, l'analyse est considérée comme incomplète -> erreur remontée.
        if (input == null || String.isBlank(input.companyName)) {
            throw new AuraHandledException(System.Label.BDL_Error_AnalysisFailed);
        }

        Account acc = findAccount(input.siret, input.companyName);
        if (acc == null) {
            acc = new Account(Name = input.companyName, SIRET__c = input.siret);
            insert acc;
            res.accountStatus = 'created';
        } else {
            res.accountStatus = 'existing';
        }
        res.accountId = acc.Id;

        String key = BDL_AddressNormalizer.buildKey(input.street, input.postalCode, input.city);
        Delivery_Point__c dp = findDeliveryPoint(acc.Id, key);
        if (dp == null) {
            dp = new Delivery_Point__c(
                Name = String.isBlank(input.siteName)
                    ? (String.isBlank(input.city) ? 'Point de livraison' : input.city)
                    : input.siteName,
                Account__c = acc.Id,
                Street__c = input.street,
                PostalCode__c = input.postalCode,
                City__c = input.city,
                Country__c = String.isBlank(input.country) ? 'France' : input.country,
                Site_Contact__c = input.siteContact,
                Phone__c = input.phone
            );
            insert dp;
            res.deliveryPointStatus = 'created';
        } else {
            res.deliveryPointStatus = 'existing';
        }
        res.deliveryPointId = dp.Id;

        if (input.contentDocumentId != null) {
            linkDocument(input.contentDocumentId, dp.Id);
        }
        return res;
    }

    private static Account findAccount(String siret, String companyName) {
        if (String.isNotBlank(siret)) {
            List<Account> bySiret = [SELECT Id FROM Account WHERE SIRET__c = :siret LIMIT 1];
            if (!bySiret.isEmpty())
                return bySiret[0];
        }
        if (String.isNotBlank(companyName)) {
            List<Account> byName = [SELECT Id FROM Account WHERE Name = :companyName LIMIT 1];
            if (!byName.isEmpty())
                return byName[0];
        }
        return null;
    }

    private static Delivery_Point__c findDeliveryPoint(Id accountId, String key) {
        for (Delivery_Point__c dp : [
            SELECT Id, Street__c, PostalCode__c, City__c
            FROM Delivery_Point__c
            WHERE Account__c = :accountId
        ]) {
            if (BDL_AddressNormalizer.buildKey(dp.Street__c, dp.PostalCode__c, dp.City__c) == key) {
                return dp;
            }
        }
        return null;
    }

    @AuraEnabled
    public static void linkDocument(Id contentDocumentId, Id linkedEntityId) {
        if (contentDocumentId == null || linkedEntityId == null)
            return;
        Integer existing = [
            SELECT COUNT()
            FROM ContentDocumentLink
            WHERE ContentDocumentId = :contentDocumentId AND LinkedEntityId = :linkedEntityId
        ];
        if (existing > 0)
            return;
        ContentDocumentLink link = new ContentDocumentLink();
        link.ContentDocumentId = contentDocumentId;
        link.LinkedEntityId = linkedEntityId;
        link.ShareType = 'V';
        link.Visibility = 'AllUsers';
        insert link;
    }

    private static String invokePromptTemplate(ContentDocument doc) {
        ConnectApi.WrappedValue wrapped = new ConnectApi.WrappedValue();
        wrapped.value = new Map<String, String>{ 'id' => doc.Id, 'type' => 'ContentDocument' };
        Map<String, ConnectApi.WrappedValue> inputs = new Map<String, ConnectApi.WrappedValue>();
        inputs.put(INPUT_PARAM, wrapped);
        ConnectApi.EinsteinPromptTemplateGenerationsInput genInput = new ConnectApi.EinsteinPromptTemplateGenerationsInput();
        genInput.inputParams = inputs;
        genInput.additionalConfig = new ConnectApi.EinsteinLlmAdditionalConfigInput();
        genInput.isPreview = false;
        ConnectApi.EinsteinPromptTemplateGenerationsRepresentation response = ConnectApi.EinsteinLLM.generateMessagesForPromptTemplate(
            PROMPT_TEMPLATE,
            genInput
        );
        if (response == null || response.generations == null || response.generations.isEmpty()) {
            String details = '';
            if (response != null && response.generationErrors != null && !response.generationErrors.isEmpty()) {
                details = ' | ' + response.generationErrors[0].errorMessage;
            }
            throw new BDL_ProcessorException('Empty response from prompt template ' + PROMPT_TEMPLATE + details);
        }
        return response.generations[0].text;
    }

    public class DeliveryInput {
        @AuraEnabled
        public String companyName;
        @AuraEnabled
        public String siret;
        @AuraEnabled
        public String siteName;
        @AuraEnabled
        public String street;
        @AuraEnabled
        public String postalCode;
        @AuraEnabled
        public String city;
        @AuraEnabled
        public String country;
        @AuraEnabled
        public String siteContact;
        @AuraEnabled
        public String phone;
        @AuraEnabled
        public Id contentDocumentId;
    }

    public class DeliveryResult {
        @AuraEnabled
        public Id contentDocumentId;
        @AuraEnabled
        public String title;
        @AuraEnabled
        public String companyName;
        @AuraEnabled
        public String siret;
        @AuraEnabled
        public String siteName;
        @AuraEnabled
        public String street;
        @AuraEnabled
        public String postalCode;
        @AuraEnabled
        public String city;
        @AuraEnabled
        public String country;
        @AuraEnabled
        public String siteContact;
        @AuraEnabled
        public String phone;
        @AuraEnabled
        public String rawResponse;
        @AuraEnabled
        public String status;
        @AuraEnabled
        public String errorMessage;
    }

    public class DeliveryCreateResult {
        @AuraEnabled
        public String accountStatus;
        @AuraEnabled
        public Id accountId;
        @AuraEnabled
        public String deliveryPointStatus;
        @AuraEnabled
        public Id deliveryPointId;
        @AuraEnabled
        public String errorMessage;
    }

    public class BDL_ProcessorException extends Exception {
    }
}
