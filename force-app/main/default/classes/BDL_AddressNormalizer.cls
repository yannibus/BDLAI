public with sharing class BDL_AddressNormalizer {
    private static final Map<String, String> ABBREV = new Map<String, String>{
        'r' => 'rue',
        'av' => 'avenue',
        'ave' => 'avenue',
        'bd' => 'boulevard',
        'bld' => 'boulevard',
        'imp' => 'impasse',
        'pl' => 'place',
        'rte' => 'route',
        'ch' => 'chemin',
        'all' => 'allee',
        'sq' => 'square',
        'zi' => 'zone industrielle',
        'za' => 'zone activite',
        'st' => 'saint',
        'ste' => 'sainte'
    };
    public static String buildKey(String street, String postalCode, String city) {
        List<String> parts = new List<String>{
            normalizeToken(street),
            normalizeToken(postalCode),
            normalizeToken(city)
        };
        String result = String.join(parts, '|');
        return (result.replace('|', '').trim().length() == 0) ? '' : result.trim();
    }
    private static String normalizeToken(String input) {
        if (String.isBlank(input))
            return '';
        String s = input.toLowerCase();
        s = stripAccents(s);
        s = s.replaceAll('[^a-z0-9 ]', ' ');
        s = s.replaceAll('\\s+', ' ').trim();
        List<String> out = new List<String>();
        for (String w : s.split(' ')) {
            out.add(ABBREV.containsKey(w) ? ABBREV.get(w) : w);
        }
        return String.join(out, ' ');
    }
    private static String stripAccents(String s) {
        return s
            .replaceAll('[àâä]', 'a')
            .replaceAll('[éèêë]', 'e')
            .replaceAll('[îï]', 'i')
            .replaceAll('[ôö]', 'o')
            .replaceAll('[ûüù]', 'u')
            .replaceAll('ç', 'c');
    }
}
