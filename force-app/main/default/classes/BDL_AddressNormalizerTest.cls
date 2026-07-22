@IsTest
private class BDL_AddressNormalizerTest {
    @IsTest
    static void normalizes_case_accents_and_abbreviations() {
        String a = BDL_AddressNormalizer.buildKey('12 R de la Gare', '35650', 'Le Rheu');
        String b = BDL_AddressNormalizer.buildKey('12 rue de la gare', '35650', 'LE RHEU');
        System.assertEquals(b, a, 'Variantes doivent produire la meme cle');
    }
    @IsTest
    static void expands_common_abbreviations() {
        String key = BDL_AddressNormalizer.buildKey('5 Bd Voltaire', '75011', 'Paris');
        System.assert(key.contains('boulevard'), 'bd doit devenir boulevard : ' + key);
    }
    @IsTest
    static void different_addresses_differ() {
        String a = BDL_AddressNormalizer.buildKey('12 rue de la Gare', '35650', 'Le Rheu');
        String b = BDL_AddressNormalizer.buildKey('14 rue de la Gare', '35650', 'Le Rheu');
        System.assertNotEquals(a, b);
    }
    @IsTest
    static void handles_null_safely() {
        System.assertEquals('', BDL_AddressNormalizer.buildKey(null, null, null));
    }
}
