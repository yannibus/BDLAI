@IsTest
private class BDL_DeliveryProcessorTest {
    private static Id newDoc(String name) {
        ContentVersion cv = new ContentVersion(
            Title = name,
            PathOnClient = name,
            VersionData = Blob.valueOf('test'),
            Origin = 'H'
        );
        insert cv;
        return [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id].ContentDocumentId;
    }

    @IsTest
    static void creates_account_and_delivery_point_when_new() {
        Id docId = newDoc('bdl1.pdf');
        BDL_DeliveryProcessor.DeliveryInput input = new BDL_DeliveryProcessor.DeliveryInput();
        input.companyName = 'Transports Anon';
        input.siret = '12345678900012';
        input.siteName = 'Entrepot Rennes-Sud';
        input.street = '12 rue de la Gare';
        input.postalCode = '35650';
        input.city = 'Le Rheu';
        input.country = 'France';
        input.contentDocumentId = docId;

        Test.startTest();
        BDL_DeliveryProcessor.DeliveryCreateResult res = BDL_DeliveryProcessor.processDelivery(input);
        Test.stopTest();

        System.assertEquals('created', res.accountStatus);
        System.assertEquals('created', res.deliveryPointStatus);
        System.assertNotEquals(null, res.accountId);
        System.assertNotEquals(null, res.deliveryPointId);
        Integer links = [
            SELECT COUNT()
            FROM ContentDocumentLink
            WHERE LinkedEntityId = :res.deliveryPointId AND ContentDocumentId = :docId
        ];
        System.assertEquals(1, links, 'Le fichier doit etre lie au point de livraison');
    }

    @IsTest
    static void reuses_existing_account_by_siret_and_creates_new_point() {
        Account a = new Account(Name = 'Ancien Nom', SIRET__c = '99988877700011');
        insert a;
        Id docId = newDoc('bdl2.png');
        BDL_DeliveryProcessor.DeliveryInput input = new BDL_DeliveryProcessor.DeliveryInput();
        input.companyName = 'Nom Different';
        input.siret = '99988877700011';
        input.street = '5 boulevard Voltaire';
        input.postalCode = '75011';
        input.city = 'Paris';
        input.contentDocumentId = docId;

        Test.startTest();
        BDL_DeliveryProcessor.DeliveryCreateResult res = BDL_DeliveryProcessor.processDelivery(input);
        Test.stopTest();

        System.assertEquals('existing', res.accountStatus);
        System.assertEquals(a.Id, res.accountId);
        System.assertEquals('created', res.deliveryPointStatus);
    }

    @IsTest
    static void reuses_existing_delivery_point_when_address_matches() {
        Account a = new Account(Name = 'Client', SIRET__c = '11122233300044');
        insert a;
        Delivery_Point__c dp = new Delivery_Point__c(
            Name = 'Site A',
            Account__c = a.Id,
            Street__c = '12 rue de la Gare',
            PostalCode__c = '35650',
            City__c = 'Le Rheu'
        );
        insert dp;
        Id docId = newDoc('bdl3.pdf');

        BDL_DeliveryProcessor.DeliveryInput input = new BDL_DeliveryProcessor.DeliveryInput();
        input.companyName = 'Client';
        input.siret = '11122233300044';
        input.street = '12 R de la gare';
        input.postalCode = '35650';
        input.city = 'LE RHEU';
        input.contentDocumentId = docId;

        Test.startTest();
        BDL_DeliveryProcessor.DeliveryCreateResult res = BDL_DeliveryProcessor.processDelivery(input);
        Test.stopTest();

        System.assertEquals('existing', res.accountStatus);
        System.assertEquals('existing', res.deliveryPointStatus);
        System.assertEquals(dp.Id, res.deliveryPointId);
        Integer links = [
            SELECT COUNT()
            FROM ContentDocumentLink
            WHERE LinkedEntityId = :dp.Id AND ContentDocumentId = :docId
        ];
        System.assertEquals(1, links, 'Le fichier doit etre lie au point existant');
    }

    @IsTest
    static void upload_creates_content_version() {
        String b64 = EncodingUtil.base64Encode(Blob.valueOf('hello'));
        Test.startTest();
        Id docId = BDL_DeliveryProcessor.uploadDocument('bdl.pdf', b64);
        Test.stopTest();
        System.assertNotEquals(null, docId);
    }
}
