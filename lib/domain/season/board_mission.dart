/// Status negosiasi misi dewan, disimpan di payload pesan sambutan:
/// `target:5;g:-,w0,l` → target awal 5; misi 1 belum dinegosiasikan, misi 2
/// berhasil (opsi ke-0), misi 3 gagal. `-` = belum, `w<i>` = berhasil dengan
/// opsi i, `l` = gagal.
class BoardMission {
  const BoardMission(this.target, this.codes);

  /// Target posisi utama awal (sebelum negosiasi).
  final int target;
  final List<String> codes;

  static bool isWelcome(String? payload) =>
      payload?.startsWith('target:') ?? false;

  static BoardMission? parse(String? payload) {
    if (!isWelcome(payload)) return null;
    final parts = payload!.split(';');
    final target = int.tryParse(parts.first.substring(7));
    if (target == null) return null;
    var codes = <String>[];
    for (final p in parts.skip(1)) {
      if (p.startsWith('g:')) codes = p.substring(2).split(',');
    }
    return BoardMission(target, codes);
  }

  String codeOf(int goal) => goal < codes.length ? codes[goal] : '-';

  bool isOpen(int goal) => codeOf(goal) == '-';
  bool isWon(int goal) => codeOf(goal).startsWith('w');
  bool isLost(int goal) => codeOf(goal) == 'l';

  /// Indeks opsi yang berhasil dinegosiasikan, atau null.
  int? wonOption(int goal) =>
      isWon(goal) ? int.tryParse(codeOf(goal).substring(1)) : null;

  /// Target posisi utama setelah negosiasi (opsi ke-i = target + i + 1).
  int get mainTarget => target + (wonOption(0) ?? -1) + 1;

  BoardMission with_(int goal, String code) {
    final next = [for (var i = 0; i < 3; i++) codeOf(i)];
    next[goal] = code;
    return BoardMission(target, next);
  }

  String encode() => 'target:$target;g:${[for (var i = 0; i < 3; i++) codeOf(i)].join(',')}';
}
