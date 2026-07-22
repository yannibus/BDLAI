public class BDL_PromptJsonParser {
    public static ParsedDelivery parseOne(String jsonString) {
        ParsedDelivery d = new ParsedDelivery();
        if (String.isBlank(jsonString))
            return d;
        String cleaned = stripCodeFences(jsonString);
        try {
            Map<String, Object> data = (Map<String, Object>) JSON.deserializeUntyped(cleaned);
            d.companyName = readString(data, 'companyName');
            d.siret = readString(data, 'siret');
            d.siteName = readString(data, 'siteName');
            d.street = readString(data, 'street');
            d.postalCode = readString(data, 'postalCode');
            d.city = readString(data, 'city');
            d.country = readString(data, 'country');
            d.siteContact = readString(data, 'siteContact');
            d.phone = readString(data, 'phone');
        } catch (Exception e) {
            System.debug('BDL_PromptJsonParser error: ' + e.getMessage() + ' | raw: ' + jsonString);
            d.errorMessage = e.getMessage();
        }
        return d;
    }
    private static String stripCodeFences(String raw) {
        String s = raw.trim();
        if (s.startsWith('```')) {
            s = s.replaceFirst('^```(?:json)?\\s*', '');
            s = s.replaceFirst('\\s*```\\s*$', '');
        }
        return s;
    }
    private static String readString(Map<String, Object> data, String key) {
        if (!data.containsKey(key) || data.get(key) == null)
            return null;
        String v = String.valueOf(data.get(key));
        if (String.isBlank(v) || v.equalsIgnoreCase('N/A'))
            return null;
        return v;
    }
    public class ParsedDelivery {
        public String companyName;
        public String siret;
        public String siteName;
        public String street;
        public String postalCode;
        public String city;
        public String country;
        public String siteContact;
        public String phone;
        public String errorMessage;
    }
}
