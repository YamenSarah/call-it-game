import 'package:app/diagnosis/models/diagnosis.dart';
import 'package:equatable/equatable.dart';

/// A suggestion: the [diagnosis], and the alias the query matched when it
/// matched an alias rather than the name (shown as "DKA" under "Diabetic
/// ketoacidosis").
class DiagnosisMatch extends Equatable {
  const new(this.diagnosis, {this.matchedAlias});

  final Diagnosis diagnosis;
  final String? matchedAlias;

  @override
  List<Object?> get props => [diagnosis, matchedAlias];
}

/// Ranks the vocabulary against what the player has typed. It only ever
/// sees the fixed list and the query, never the case, so its ranking can't
/// favour today's answer.
class DiagnosisSearch {
  new(List<Diagnosis> diagnoses)
    : _entries = [
        for (final diagnosis in diagnoses)
          _Entry(diagnosis, [
            _Term(foldDiagnosis(diagnosis.name), null),
            for (final alias in diagnosis.aliases)
              _Term(foldDiagnosis(alias), alias),
          ]),
      ];
  const new _empty() : _entries = const [];

  static const empty = DiagnosisSearch._empty();

  /// Queries shorter than this suggest nothing.
  static const int minQueryLength = 2;

  final List<_Entry> _entries;

  bool get isEmpty => _entries.isEmpty;

  /// The best [limit] matches for [query]: exact, then names that start with
  /// it, then a word that starts with it, then (3+ letters) anywhere. Ties go
  /// to the shorter, then alphabetically first name.
  List<DiagnosisMatch> suggest(String query, {int limit = 6}) {
    final folded = foldDiagnosis(query);
    if (folded.length < minQueryLength) return const [];
    final words = folded.split(' ');
    final ranked = <(int, _Entry, String?)>[];
    for (final entry in _entries) {
      int? best;
      String? alias;
      for (final term in entry.terms) {
        final rank = _rank(term.folded, folded, words);
        // Strictly better only, so the name wins a tie with an alias.
        if (rank != null && (best == null || rank < best)) {
          best = rank;
          alias = term.alias;
        }
      }
      if (best != null) ranked.add((best, entry, alias));
    }
    ranked.sort((a, b) {
      final byRank = a.$1.compareTo(b.$1);
      if (byRank != 0) return byRank;
      final nameA = a.$2.diagnosis.name;
      final nameB = b.$2.diagnosis.name;
      final byLength = nameA.length.compareTo(nameB.length);
      return byLength != 0 ? byLength : nameA.compareTo(nameB);
    });
    return [
      for (final (_, entry, alias) in ranked.take(limit))
        DiagnosisMatch(entry.diagnosis, matchedAlias: alias),
    ];
  }

  static int? _rank(String term, String query, List<String> words) {
    if (term == query) return 0;
    if (term.startsWith(query)) return 1;
    if (term.contains(' $query')) return 2;
    final termWords = term.split(' ');
    if (words.length > 1 &&
        words.every((w) => termWords.any((t) => t.startsWith(w)))) {
      return 3;
    }
    if (query.length >= 3 && term.contains(query)) return 4;
    return null;
  }
}

class _Entry {
  new(this.diagnosis, this.terms);

  final Diagnosis diagnosis;
  final List<_Term> terms;
}

class _Term {
  new(this.folded, this.alias);

  final String folded;
  final String? alias;
}

const _accents = {
  'à': 'a', 'á': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a', 'å': 'a', //
  'ç': 'c', 'è': 'e', 'é': 'e', 'ê': 'e', 'ë': 'e', //
  'ì': 'i', 'í': 'i', 'î': 'i', 'ï': 'i', 'ñ': 'n', //
  'ò': 'o', 'ó': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o', 'ø': 'o', //
  'ù': 'u', 'ú': 'u', 'û': 'u', 'ü': 'u', 'ý': 'y', 'ÿ': 'y',
};

final _accented = RegExp('[${_accents.keys.join()}]');
// Combining accents, from text typed or pasted in decomposed form (NFD).
final _marks = RegExp(r'\p{M}', unicode: true);
final _punctuation = RegExp(r'[^\p{L}\p{N}\s]', unicode: true);
final _britishDigraph = RegExp('ae|oe');
final _spaces = RegExp(r'\s+');

/// Folds a diagnosis for matching the way the server's `normalizeAnswer`
/// does: lower case, no accents or punctuation, British "ae"/"oe" read as
/// "e", single spaces. So "haem" finds "Hemorrhagic stroke".
String foldDiagnosis(String text) => text
    .toLowerCase()
    .replaceAllMapped(_accented, (m) => _accents[m[0]]!)
    .replaceAll(_marks, '')
    .replaceAll(_punctuation, ' ')
    .replaceAll(_britishDigraph, 'e')
    .replaceAll(_spaces, ' ')
    .trim();
