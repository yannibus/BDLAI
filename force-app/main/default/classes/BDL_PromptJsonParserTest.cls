@IsTest
private class BDL_PromptJsonParserTest {
    @IsTest
    static void parses_delivery_fields_with_code_fences() {
        String raw =
            '```json\n{"companyName":"Transports Anon","siret":"12345678900012",' +
            '"siteName":"Entrepot Rennes Sud","street":"12 rue de la Gare","postalCode":"35650",' +
            '"city":"Le Rheu","country":"France","siteContact":"M. Dupont","phone":"0299000000"}\n```';
        BDL_PromptJsonParser.ParsedDelivery d = BDL_PromptJsonParser.parseOne(raw);
        System.assertEquals('Transports Anon', d.companyName);
        System.assertEquals('12345678900012', d.siret);
        System.assertEquals('35650', d.postalCode);
        System.assertEquals('Le Rheu', d.city);
    }
    @IsTest
    static void na_becomes_null() {
        BDL_PromptJsonParser.ParsedDelivery d = BDL_PromptJsonParser.parseOne(
            '{"companyName":"X","siret":"N/A","city":"Paris"}'
        );
        System.assertEquals(null, d.siret);
        System.assertEquals('X', d.companyName);
    }
    @IsTest
    static void invalid_json_sets_error() {
        BDL_PromptJsonParser.ParsedDelivery d = BDL_PromptJsonParser.parseOne('not json');
        System.assertNotEquals(null, d.errorMessage);
    }
}
