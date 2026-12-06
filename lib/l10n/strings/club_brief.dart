import 'tr_entry.dart';

/// Dialog konfirmasi klub (Karier Baru): detail, visi, dan misi dewan.
const Map<String, Tr> clubBriefStrings = {
  'brief.reputation': (en: 'Reputation', id: 'Reputasi', fr: 'Réputation'),
  'brief.reputationRank': (
    en: '/ 100 · ranked {rank} of {teams}',
    id: '/ 100 · peringkat {rank} dari {teams}',
    fr: '/ 100 · {rank}e sur {teams}',
  ),
  'brief.balance': (en: 'Balance', id: 'Saldo', fr: 'Solde'),
  'brief.transfer': (
    en: 'Transfer budget',
    id: 'Anggaran transfer',
    fr: 'Budget transferts',
  ),
  'brief.wage': (
    en: 'Wage budget',
    id: 'Anggaran gaji',
    fr: 'Budget salaires',
  ),
  'brief.seats': (
    en: '{n} seats',
    id: '{n} kursi',
    fr: '{n} places',
  ),
  'brief.vision': (en: 'Club vision', id: 'Visi klub', fr: 'Vision du club'),
  'brief.mission': (
    en: 'Board mission · Season {season}',
    id: 'Misi dewan · Musim {season}',
    fr: 'Mission de la direction · Saison {season}',
  ),
  'brief.main': (en: 'Main goal', id: 'Utama', fr: 'Principal'),
  'brief.bonus': (en: 'Extra', id: 'Tambahan', fr: 'Bonus'),
  'brief.finance': (en: 'Finance', id: 'Keuangan', fr: 'Finances'),
  'brief.vision.contender': (
    en:
        'Compete for the title and the top places every season, building around a strong first team.',
    id:
        'Bersaing memperebutkan gelar dan papan atas setiap musim, dengan tim utama yang kuat sebagai fondasi.',
    fr:
        'Jouer le titre et le haut du tableau chaque saison, avec une équipe première solide comme base.',
  ),
  'brief.vision.upperMid': (
    en:
        'Establish the club in the upper half and fight for a place among the best.',
    id:
        'Memantapkan klub di papan atas klasemen dan berjuang masuk jajaran terbaik.',
    fr:
        'Installer le club dans la première moitié du classement et viser le haut du tableau.',
  ),
  'brief.vision.midTable': (
    en:
        'Stay safely in mid-table while developing players and growing the club step by step.',
    id:
        'Bertahan aman di papan tengah sambil mengembangkan pemain dan membesarkan klub selangkah demi selangkah.',
    fr:
        'Rester à l\'abri en milieu de tableau tout en faisant progresser les joueurs et le club.',
  ),
  'brief.vision.survival': (
    en:
        'Survival first: stay clear of the drop and build a stable base for the future.',
    id:
        'Bertahan lebih dulu: jauhi zona degradasi dan bangun fondasi yang stabil untuk masa depan.',
    fr:
        'Le maintien d\'abord : éviter la relégation et bâtir une base stable pour l\'avenir.',
  ),
  'brief.goal.position': (
    en: 'Finish {n, ordinal} or better',
    id: 'Finis di posisi {n} atau lebih baik',
    fr: 'Finir {n, ordinal}e ou mieux',
  ),
  'brief.goal.promotion': (
    en: 'Win promotion to the top division',
    id: 'Raih promosi ke divisi teratas',
    fr: 'Obtenir la montée en première division',
  ),
  'brief.goal.europe': (
    en: 'Qualify for European competition',
    id: 'Lolos ke kompetisi Eropa',
    fr: 'Se qualifier pour une coupe d\'Europe',
  ),
  'brief.goal.safe': (
    en: 'Stay out of the relegation zone',
    id: 'Hindari zona degradasi',
    fr: 'Éviter la zone de relégation',
  ),
  'brief.goal.upperHalf': (
    en: 'Finish in the top {n}',
    id: 'Finis di {n} besar',
    fr: 'Finir dans les {n} premiers',
  ),
  'brief.goal.wages': (
    en: 'Keep wages within the budget',
    id: 'Jaga gaji di bawah anggaran',
    fr: 'Rester dans le budget salaires',
  ),
  'brief.goal.wagesOver': (en: 'Wages at most {n}% over budget', id: 'Gaji maks. {n}% di atas anggaran', fr: 'Salaires : au plus {n} % au-dessus du budget'),
  'board.title': (en: 'Message from the board', id: 'Pesan dari dewan', fr: 'Message de la direction'),
  'board.hint': (en: 'You can negotiate each mission target once before agreeing to it.', id: 'Kamu bisa menegosiasikan target tiap misi satu kali sebelum menyepakatinya.', fr: 'Tu peux négocier chaque objectif une fois avant de l\'accepter.'),
  'board.agreed': (en: 'Agreed', id: 'Sudah disepakati', fr: 'Accepté'),
  'board.oneEach': (en: 'One negotiation per mission', id: 'Satu negosiasi per misi', fr: 'Une négociation par mission'),
  'board.negotiate': (en: 'Negotiate ›', id: 'Negosiasi ›', fr: 'Négocier ›'),
  'board.won': (en: 'Target lowered', id: 'Target turun', fr: 'Objectif abaissé'),
  'board.lost': (en: 'Negotiation refused', id: 'Negosiasi ditolak', fr: 'Négociation refusée'),
  'board.accept': (en: 'Accept board mission', id: 'Terima misi dewan', fr: 'Accepter la mission'),
  'board.negoTitle': (en: 'Negotiate board mission', id: 'Negosiasi misi dewan', fr: 'Négocier la mission'),
  'board.current': (en: 'Current board mission', id: 'Misi dewan saat ini', fr: 'Mission actuelle'),
  'board.askLower': (en: 'Ask for a lower target', id: 'Ajukan target yang lebih rendah', fr: 'Demander un objectif plus bas'),
  'board.note': (en: 'If it works the target drops; if not, it stays.', id: 'Jika berhasil target turun, jika gagal target tetap.', fr: 'En cas de succès l\'objectif baisse, sinon il reste.'),
  'board.submit': (en: 'Submit negotiation', id: 'Ajukan negosiasi', fr: 'Soumettre la négociation'),
  'board.waiting': (en: 'The board is deliberating…', id: 'Dewan sedang berunding…', fr: 'La direction délibère…'),
  'board.proposing': (en: 'Proposing: {goal}', id: 'Mengajukan: {goal}', fr: 'Proposition : {goal}'),
  'board.resultTitle': (en: 'Negotiation result', id: 'Hasil negosiasi', fr: 'Résultat de la négociation'),
  'board.success': (en: 'Negotiation succeeded', id: 'Negosiasi berhasil', fr: 'Négociation réussie'),
  'board.fail': (en: 'Negotiation failed', id: 'Negosiasi gagal', fr: 'Négociation échouée'),
  'board.successBody': (en: 'The board agreed to lower the mission target.', id: 'Dewan setuju menurunkan target misi.', fr: 'La direction accepte d\'abaisser l\'objectif.'),
  'board.failBody': (en: 'The board keeps the original target. This mission cannot be negotiated again.', id: 'Dewan tetap pada target semula. Misi ini tidak bisa dinegosiasikan lagi.', fr: 'La direction maintient l\'objectif. Cette mission ne peut plus être négociée.'),
  'board.prevTarget': (en: 'Previous target', id: 'Target sebelumnya', fr: 'Objectif précédent'),
  'board.newTarget': (en: 'New target', id: 'Target baru', fr: 'Nouvel objectif'),
  'board.mission': (en: 'Mission', id: 'Misi', fr: 'Mission'),
  'board.target': (en: 'Target', id: 'Target', fr: 'Objectif'),
  'board.unchanged': (en: 'Unchanged', id: 'Tidak berubah', fr: 'Inchangé'),
  'board.back': (en: 'Back to board mission', id: 'Kembali ke misi dewan', fr: 'Retour à la mission'),
  'board.easeSmall': (en: 'Small concession', id: 'Kelonggaran kecil', fr: 'Petite concession'),
  'board.easeBig': (en: 'Big concession', id: 'Kelonggaran besar', fr: 'Grande concession'),
  'board.chance': (en: '{n}% chance', id: 'Peluang {n}%', fr: '{n} % de chances'),
};
