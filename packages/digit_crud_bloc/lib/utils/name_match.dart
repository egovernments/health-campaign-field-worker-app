/// The name rule of the dedupe service, for the search on the phone.
///
/// The service has the same rule in `NameCleaner.java` and in the SQL function
/// `name_score`. The file `test/name-rule-cases.csv` is a copy of the test
/// cases of the service. Change both sides together.
library;

const String _marked =
    'àáâãäåçèéêëìíîïñòóôõöùúûüýÿāăąćĉċčďēĕėęěĝğġģĥĩīĭįĵķĺļľńņňōŏő'
    'ŕŗřśŝşšţťũūŭůűųŵŷźżžơưǎǐǒǔǖǘǚǜǟǡǧǩǫǭǰǵǹǻȁȃȅȇȉȋȍȏȑȓȕȗșțȟȧȩȫȭȯ'
    'ȱȳḁḃḅḇḉḋḍḏḑḓḕḗḙḛḝḟḡḣḥḧḩḫḭḯḱḳḵḷḹḻḽḿṁṃṅṇṉṋṍṏṑṓṕṗṙṛṝṟṡṣṥṧṩṫṭṯṱṳ'
    'ṵṷṹṻṽṿẁẃẅẇẉẋẍẏẑẓẕẖẗẘẙạảấầẩẫậắằẳẵặẹẻẽếềểễệỉịọỏốồổỗộớờởỡợụủứừử'
    'ữựỳỵỷỹ';
const String _plain =
    'aaaaaaceeeeiiiinooooouuuuyyaaaccccdeeeeegggghiiiijklllnnnooo'
    'rrrssssttuuuuuuwyzzzouaiouuuuuaagkoojgnaaaeeiioorruusthaeooo'
    'oyabbbcdddddeeeeefghhhhhiikkkllllmmmnnnnoooopprrrrsssssttttu'
    'uuuuvvwwwwwxxyzzzhtwyaaaaaaaaaaaaeeeeeeeeiioooooooooooouuuuu'
    'uuyyyy';

const Map<String, String> _special = {
  'ɗ': 'd',
  'ɓ': 'b',
  'ƙ': 'k',
  'ƴ': 'y',
  'ŋ': 'n',
  'ø': 'o',
  'ł': 'l',
  'đ': 'd',
  'æ': 'ae',
  'œ': 'oe',
  'ß': 'ss',
};

final RegExp _marks = RegExp(r'\p{M}', unicode: true);
final RegExp _apostrophes = RegExp("['’‘ʼʹ`]");
final RegExp _notInName = RegExp(r'[^\p{L}\p{Nd}]+', unicode: true);
final RegExp _doubleLetter = RegExp(r'(\p{L})\1+', unicode: true);

/// Lower case, without marks and punctuation, each double letter as one letter.
String nameKey(String? name) {
  if (name == null) return '';
  final letters = StringBuffer();
  for (final rune in name.toLowerCase().runes) {
    final letter = String.fromCharCode(rune);
    final marked = _marked.indexOf(letter);
    letters.write(marked >= 0 ? _plain[marked] : _special[letter] ?? letter);
  }
  return letters
      .toString()
      .replaceAll(_marks, '')
      .replaceAll(_apostrophes, '')
      .replaceAll(_notInName, ' ')
      .trim()
      .replaceAllMapped(_doubleLetter, (m) => m[1]!);
}

/// 0 when the names do not match, else a value up to 1.
///
/// Every word of the shorter name must match a different word of the longer
/// name. Words match when they are equal or differ by one letter (two letters
/// from seven letters on).
double nameScore(String keyA, String keyB) {
  if (keyA.isEmpty || keyB.isEmpty) return 0;
  var short = keyA.split(' ');
  List<String?> long = keyB.split(' ');
  if (short.length > long.length) {
    final other = short;
    short = keyB.split(' ');
    long = other;
  }

  final open = <String>[];
  for (final word in short) {
    final hit = long.indexOf(word);
    if (hit < 0) {
      open.add(word);
    } else {
      long = [...long]..[hit] = null;
    }
  }
  for (final word in open) {
    final hit = long.indexWhere((w) => w != null && _isNear(word, w));
    if (hit < 0) return 0;
    long = [...long]..[hit] = null;
  }
  return short.length / long.length * (1 - 0.1 * open.length / short.length);
}

bool _isNear(String a, String b) {
  final shorter = a.length < b.length ? a.length : b.length;
  if (shorter < 4) return false;
  final limit = shorter >= 7 ? 2 : 1;
  return (a.length - b.length).abs() <= limit && _distance(a, b) <= limit;
}

/// Levenshtein distance.
int _distance(String a, String b) {
  var above = List<int>.generate(b.length + 1, (i) => i);
  for (var i = 1; i <= a.length; i++) {
    final row = List<int>.filled(b.length + 1, i);
    for (var j = 1; j <= b.length; j++) {
      final change = above[j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1);
      final gap = (above[j] < row[j - 1] ? above[j] : row[j - 1]) + 1;
      row[j] = change < gap ? change : gap;
    }
    above = row;
  }
  return above[b.length];
}
