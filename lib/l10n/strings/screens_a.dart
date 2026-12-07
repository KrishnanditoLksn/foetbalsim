import 'tr_entry.dart';

/// Layar awal, muat karier, karier baru, navigasi, beranda, skuad, pemain,
/// taktik.
const Map<String, Tr> screensAStrings = {
  // --- Layar awal ---
  'start.tagline': (
    en:
        'Your club. Your tactics. Every transfer, every decision, every final whistle.',
    id:
        'Klubmu. Taktikmu. Setiap transfer, setiap keputusan, sampai peluit akhir.',
    fr:
        'Votre club. Vos tactiques. Chaque transfert, chaque décision, jusqu\'au coup de sifflet final.',
  ),
  'start.newCareer': (
    en: 'Start a new career',
    id: 'Mulai karier baru',
    fr: 'Nouvelle carrière',
  ),
  'start.allSaves': (
    en: 'View all saves',
    id: 'Lihat semua save',
    fr: 'Voir toutes les sauvegardes',
  ),
  'start.continue': (
    en: 'Continue career',
    id: 'Lanjutkan karier',
    fr: 'Reprendre la carrière',
  ),
  'start.openFailed': (
    en: 'Could not open the save: {error}',
    id: 'Save tidak bisa dibuka: {error}',
    fr: 'Impossible d\'ouvrir la sauvegarde : {error}',
  ),

  // --- Muat karier ---
  'load.title': (
    en: 'Load Career',
    id: 'Muat Karier',
    fr: 'Charger une carrière',
  ),
  'load.reload': (en: 'Reload', id: 'Muat ulang', fr: 'Actualiser'),
  'load.listFailed': (
    en: 'Could not read the save list: {error}',
    id: 'Gagal membaca daftar save: {error}',
    fr: 'Impossible de lire la liste des sauvegardes : {error}',
  ),
  'load.openFailed': (
    en: 'Could not load the save: {error}',
    id: 'Gagal memuat save: {error}',
    fr: 'Impossible de charger la sauvegarde : {error}',
  ),
  'load.deleteTitle': (
    en: 'Delete save?',
    id: 'Hapus save?',
    fr: 'Supprimer la sauvegarde ?',
  ),
  'load.slot': (en: 'Slot {n}', id: 'Slot {n}', fr: 'Emplacement {n}'),
  'load.deleteBody': (
    en: 'This save will be deleted permanently and cannot be restored.',
    id: 'Save ini akan dihapus permanen dan tidak bisa dikembalikan.',
    fr: 'Cette sauvegarde sera supprimée définitivement.',
  ),
  'load.deleted': (
    en: 'Save slot {n} deleted.',
    id: 'Save slot {n} berhasil dihapus.',
    fr: 'Emplacement {n} supprimé.',
  ),
  'load.deleteFailed': (
    en: 'Could not delete save slot {n}: {error}',
    id: 'Gagal menghapus save slot {n}: {error}',
    fr: 'Impossible de supprimer l\'emplacement {n} : {error}',
  ),
  'load.empty': (
    en: 'No saved careers yet.\nStart a new career from the main menu.',
    id: 'Belum ada karier yang tersimpan.\nBuat karier baru dari menu awal.',
    fr:
        'Aucune carrière sauvegardée.\nCommencez-en une depuis le menu principal.',
  ),
  'load.gameDate': (
    en: 'Game date: {date}',
    id: 'Tanggal game: {date}',
    fr: 'Date du jeu : {date}',
  ),
  'load.savedAt': (
    en: 'Saved: {date}',
    id: 'Disimpan: {date}',
    fr: 'Sauvegardé : {date}',
  ),
  'load.brokenTitle': (
    en: 'Save cannot be read',
    id: 'Save tidak dapat dibaca',
    fr: 'Sauvegarde illisible',
  ),
  'load.brokenBody': (
    en:
        'The save file exists but its data is corrupt or incomplete. Delete it to free this slot.',
    id:
        'File save ada tetapi datanya rusak atau belum lengkap. Hapus untuk mengosongkan slot ini.',
    fr:
        'Le fichier existe mais ses données sont corrompues ou incomplètes. Supprimez-le pour libérer l\'emplacement.',
  ),
  'load.brokenShort': (
    en: 'corrupt save',
    id: 'save rusak',
    fr: 'sauvegarde corrompue',
  ),
  'load.deleteTooltip': (
    en: 'Delete save',
    id: 'Hapus save',
    fr: 'Supprimer la sauvegarde',
  ),

  // --- Karier baru ---
  'newCareer.title': (
    en: 'New Career',
    id: 'Karier Baru',
    fr: 'Nouvelle carrière',
  ),
  'newCareer.confirm': (
    en: 'Start a career as manager {name} at {club}?',
    id: 'Mulai karier sebagai manajer {name} di {club}?',
    fr: 'Commencer une carrière d\'entraîneur ({name}) à {club} ?',
  ),
  'newCareer.start': (en: 'Start', id: 'Mulai', fr: 'Commencer'),
  'newCareer.failed': (
    en: 'Could not create the career: {error}',
    id: 'Gagal membuat karier: {error}',
    fr: 'Impossible de créer la carrière : {error}',
  ),
  'newCareer.slotsFull': (
    en: 'All save slots are taken (max {max} slots).',
    id: 'Semua slot save sudah terisi (maksimal {max} slot).',
    fr: 'Tous les emplacements sont occupés ({max} maximum).',
  ),
  'newCareer.manageSaves': (en: 'Manage Saves', id: 'Kelola Save', fr: 'Gérer'),
  'newCareer.building': (
    en: 'Building the world...',
    id: 'Membangun dunia...',
    fr: 'Création du monde...',
  ),
  'newCareer.askName': (
    en: 'What\'s your name, boss?',
    id: 'Siapa namamu, manajer?',
    fr: 'Quel est votre nom, coach ?',
  ),
  'newCareer.nameLabel': (
    en: 'Manager name',
    id: 'Nama manajer',
    fr: 'Nom de l\'entraîneur',
  ),
  'newCareer.next': (en: 'Next', id: 'Lanjut', fr: 'Suivant'),
  'newCareer.leaguesFailed': (
    en: 'Could not load leagues: {error}',
    id: 'Gagal memuat liga: {error}',
    fr: 'Impossible de charger les ligues : {error}',
  ),
  'newCareer.clubsFailed': (
    en: 'Could not load clubs: {error}',
    id: 'Gagal memuat klub: {error}',
    fr: 'Impossible de charger les clubs : {error}',
  ),
  'newCareer.pickLeague': (
    en: 'Choose a league',
    id: 'Pilih liga',
    fr: 'Choisissez une ligue',
  ),
  'newCareer.leagueInfo': (
    en: 'Tier {tier} · {teams} teams · Relegation {down}',
    id: 'Tier {tier} · {teams} tim · Degradasi {down}',
    fr: 'Niveau {tier} · {teams} équipes · Relégation {down}',
  ),
  'newCareer.promotion': (
    en: 'Promotion {n}',
    id: 'Promosi {n}',
    fr: 'Promotion {n}',
  ),
  'newCareer.reputation': (
    en: 'Reputation {n}',
    id: 'Reputasi {n}',
    fr: 'Réputation {n}',
  ),
  'newCareer.finances': (
    en: 'Balance {balance} · Transfers {transfer} · Wages {wage}/yr',
    id: 'Saldo {balance} · Transfer {transfer} · Gaji {wage}/th',
    fr: 'Solde {balance} · Transferts {transfer} · Salaires {wage}/an',
  ),

  // --- Navigasi ---
  'nav.home': (en: 'Home', id: 'Beranda', fr: 'Accueil'),
  'nav.squad': (en: 'Squad', id: 'Skuad', fr: 'Effectif'),
  'nav.fixtures': (en: 'Fixtures', id: 'Jadwal', fr: 'Calendrier'),
  'nav.transfer': (en: 'Transfers', id: 'Transfer', fr: 'Transferts'),
  'nav.inbox': (en: 'Inbox', id: 'Inbox', fr: 'Messages'),

  // --- Hari (1 = Senin, sama dengan DateTime.weekday) ---
  'weekday.1': (en: 'Monday', id: 'Senin', fr: 'Lundi'),
  'weekday.2': (en: 'Tuesday', id: 'Selasa', fr: 'Mardi'),
  'weekday.3': (en: 'Wednesday', id: 'Rabu', fr: 'Mercredi'),
  'weekday.4': (en: 'Thursday', id: 'Kamis', fr: 'Jeudi'),
  'weekday.5': (en: 'Friday', id: 'Jumat', fr: 'Vendredi'),
  'weekday.6': (en: 'Saturday', id: 'Sabtu', fr: 'Samedi'),
  'weekday.7': (en: 'Sunday', id: 'Minggu', fr: 'Dimanche'),

  // --- Beranda ---
  'dash.career': (en: 'Career', id: 'Karier', fr: 'Carrière'),
  'dash.season': (
    en: 'Season {season}',
    id: 'Musim {season}',
    fr: 'Saison {season}',
  ),
  'dash.toMenu': (
    en: 'Back to main menu',
    id: 'Kembali ke menu awal',
    fr: 'Retour au menu principal',
  ),
  'dash.leaguePos': (
    en: 'League position',
    id: 'Posisi liga',
    fr: 'Classement',
  ),
  'dash.ofTeams': (
    en: 'of {n} teams',
    id: 'dari {n} tim',
    fr: 'sur {n} équipes',
  ),
  'dash.balance': (en: 'Club balance', id: 'Saldo klub', fr: 'Solde du club'),
  'dash.last5': (
    en: 'Last 5 matches',
    id: '5 laga terakhir',
    fr: '5 derniers matchs',
  ),
  'dash.yesterday': (
    en: 'Yesterday at the club ({date})',
    id: 'Kemarin di klub ({date})',
    fr: 'Hier au club ({date})',
  ),
  'dash.quietDay': (
    en: 'A quiet day, nothing important happened.',
    id: 'Hari yang tenang, tidak ada kejadian penting.',
    fr: 'Journée calme, rien d\'important.',
  ),
  'dash.nextMatch': (
    en: 'Next match',
    id: 'Laga berikutnya',
    fr: 'Prochain match',
  ),
  'dash.matchToday': (
    en: 'Match day today',
    id: 'Hari ini ada laga',
    fr: 'Jour de match',
  ),
  'dash.seasonOver': (
    en: 'The season is over.',
    id: 'Musim sudah selesai.',
    fr: 'La saison est terminée.',
  ),
  'dash.noFixtures': (
    en: 'No fixtures scheduled yet.',
    id: 'Belum ada laga terjadwal.',
    fr: 'Aucun match programmé.',
  ),
  'dash.today': (en: 'Today', id: 'Hari ini', fr: 'Aujourd\'hui'),
  'dash.tomorrow': (en: 'Tomorrow', id: 'Besok', fr: 'Demain'),
  'dash.inDays': (en: 'In {n} days', id: '{n} hari lagi', fr: 'Dans {n} jours'),
  'dash.home': (en: 'home', id: 'kandang', fr: 'domicile'),
  'dash.away': (en: 'away', id: 'tandang', fr: 'extérieur'),
  'common.round': (en: 'Matchday {n}', id: 'Pekan {n}', fr: 'Journée {n}'),
  'dash.latestNews': (
    en: 'Latest news',
    id: 'Kabar terbaru',
    fr: 'Dernières nouvelles',
  ),
  'dash.openInbox': (
    en: 'Open inbox',
    id: 'Buka inbox',
    fr: 'Ouvrir les messages',
  ),
  'dash.awaitingDecision': (
    en: 'Awaiting your decision',
    id: 'Menunggu keputusan Anda',
    fr: 'En attente de votre décision',
  ),
  'dash.decisions': (
    en:
        '{n, plural, one{Make # decision in the inbox} other{Make # decisions in the inbox}}',
    id: 'Ambil {n} keputusan di inbox',
    fr: '{n, plural, one{# décision à prendre} other{# décisions à prendre}}',
  ),
  'dash.playMatch': (
    en: 'Play match',
    id: 'Mainkan laga',
    fr: 'Jouer le match',
  ),
  'dash.seasonFinished': (
    en: 'Season over',
    id: 'Musim selesai',
    fr: 'Saison terminée',
  ),
  'dash.continue': (
    en: 'Continue to the next day',
    id: 'Lanjutkan ke hari berikutnya',
    fr: 'Passer au jour suivant',
  ),
  'dash.continueTo': (
    en: 'Continue to {day}',
    id: 'Lanjutkan ke {day}',
    fr: 'Passer à {day}',
  ),
  'dash.week': (en: 'Your week', id: 'Minggu Anda', fr: 'Votre semaine'),
  'dash.vs': (en: 'v', id: 'v', fr: 'c.'),
  'dash.stopDecision': (
    en: 'There is a decision you need to make.',
    id: 'Ada keputusan yang perlu Anda ambil.',
    fr: 'Une décision vous attend.',
  ),
  'dash.stopMatch': (
    en: 'Your team plays today.',
    id: 'Hari ini tim Anda bertanding.',
    fr: 'Votre équipe joue aujourd\'hui.',
  ),
  'dash.result': (en: 'Match result', id: 'Hasil laga', fr: 'Résultat'),
  'dash.recapGoals': (en: 'Match recap', id: 'Rekap laga', fr: 'Résumé'),
  'dash.recapNoGoals': (
    en: 'No goals scored.',
    id: 'Tanpa gol.',
    fr: 'Aucun but.',
  ),
  'dash.recapStats': (
    en: 'Match stats',
    id: 'Statistik laga',
    fr: 'Statistiques',
  ),
  'dash.recapPossession': (
    en: 'Possession',
    id: 'Penguasaan bola',
    fr: 'Possession',
  ),
  'dash.recapShots': (en: 'Shots', id: 'Tembakan', fr: 'Tirs'),
  'dash.recapOnTarget': (en: 'On target', id: 'Tepat sasaran', fr: 'Cadrés'),
  'dash.recapFouls': (en: 'Fouls', id: 'Pelanggaran', fr: 'Fautes'),
  'dash.recapYellow': (
    en: 'Yellow cards',
    id: 'Kartu kuning',
    fr: 'Cartons jaunes',
  ),
  'dash.otherMatches': (
    en: 'Other matches today',
    id: 'Laga lain hari ini',
    fr: 'Autres matchs du jour',
  ),
  'dash.noOtherMatches': (
    en: 'No other matches.',
    id: 'Tidak ada laga lain.',
    fr: 'Aucun autre match.',
  ),
  'dash.backHome': (
    en: 'Back to Home',
    id: 'Kembali ke Beranda',
    fr: 'Retour à l\'accueil',
  ),

  // --- Beranda: perbandingan laga ---
  'dash.cmp.position': (en: 'Position', id: 'Posisi', fr: 'Position'),
  'dash.cmp.points': (en: 'Points', id: 'Poin', fr: 'Points'),
  'dash.cmp.scored': (
    en: 'Goals scored',
    id: 'Gol dicetak',
    fr: 'Buts marqués',
  ),
  'dash.cmp.conceded': (
    en: 'Goals conceded',
    id: 'Kebobolan',
    fr: 'Buts encaissés',
  ),
  'dash.cmp.strength': (
    en: 'Best XI rating',
    id: 'Kekuatan 11 terbaik',
    fr: 'Niveau du meilleur XI',
  ),
  'dash.cmp.form': (en: 'Form', id: 'Performa', fr: 'Forme'),
  'dash.cmp.favourite': (
    en: 'On paper, {club} are favourites.',
    id: 'Di atas kertas, {club} diunggulkan.',
    fr: 'Sur le papier, {club} part favori.',
  ),
  'dash.cmp.even': (
    en: 'On paper, there is little between them.',
    id: 'Di atas kertas, kedua tim seimbang.',
    fr: 'Sur le papier, les deux équipes se valent.',
  ),
  'dash.cmp.lastMeeting': (
    en: 'Earlier this season: {home} {score} {away}',
    id: 'Pertemuan musim ini: {home} {score} {away}',
    fr: 'Plus tôt cette saison : {home} {score} {away}',
  ),
  'dash.cmp.firstMeeting': (
    en: 'First meeting this season.',
    id: 'Pertemuan pertama musim ini.',
    fr: 'Première confrontation de la saison.',
  ),

  // --- Beranda: posisi klub ---
  'dash.standing': (
    en: 'League',
    id: 'Liga',
    fr: 'Championnat',
  ),
  'dash.fullTable': (
    en: 'Full table',
    id: 'Klasemen lengkap',
    fr: 'Classement complet',
  ),
  'dash.target': (
    en: 'Board target: {n, ordinal}',
    id: 'Target dewan: posisi {n}',
    fr: 'Objectif du club : {n, ordinal}e',
  ),
  'dash.zone.ucl': (
    en: 'Champions League',
    id: 'Liga Champions',
    fr: 'Ligue des champions',
  ),
  'dash.zone.europe': (en: 'European', id: 'Eropa', fr: 'européenne'),
  'dash.zone.promotion': (
    en: 'automatic promotion',
    id: 'promosi langsung',
    fr: 'promotion directe',
  ),
  'dash.gap.in': (
    en:
        'Inside the {zone} places, {n, plural, one{# point} other{# points}} clear.',
    id: 'Di zona {zone}, unggul {n} poin.',
    fr: 'En zone {zone}, {n, plural, one{# point} other{# points}} d\'avance.',
  ),
  'dash.gap.inLevel': (
    en: 'Inside the {zone} places, ahead only on goal difference.',
    id: 'Di zona {zone}, unggul selisih gol saja.',
    fr: 'En zone {zone}, devant à la différence de buts.',
  ),
  'dash.gap.out': (
    en: '{n, plural, one{# point} other{# points}} off the {zone} places.',
    id: 'Tertinggal {n} poin dari zona {zone}.',
    fr: 'À {n, plural, one{# point} other{# points}} de la zone {zone}.',
  ),
  'dash.gap.outLevel': (
    en: 'Level on points with the {zone} places.',
    id: 'Sama poin dengan batas zona {zone}.',
    fr: 'À égalité de points avec la zone {zone}.',
  ),
  'dash.gap.drop': (
    en:
        'In the relegation zone, {n, plural, one{# point} other{# points}} from safety.',
    id: 'Di zona degradasi, {n} poin dari posisi aman.',
    fr:
        'En zone de relégation, à {n, plural, one{# point} other{# points}} du maintien.',
  ),
  'dash.gap.dropLevel': (
    en: 'In the relegation zone, level on points with safety.',
    id: 'Di zona degradasi, sama poin dengan posisi aman.',
    fr: 'En zone de relégation, à égalité de points avec le maintien.',
  ),
  'dash.gap.notStarted': (
    en: 'The table takes shape after the first matchday.',
    id: 'Klasemen mulai terbentuk setelah pekan pertama.',
    fr: 'Le classement prendra forme après la première journée.',
  ),

  // --- Beranda: berita ---
  'dash.news': (en: 'News', id: 'Berita', fr: 'Actualités'),
  'dash.news.league': (en: 'League', id: 'Liga', fr: 'Championnat'),
  'dash.news.transfer': (en: 'Transfers', id: 'Bursa', fr: 'Mercato'),
  'dash.news.leader': (
    en: '{club} top {league} on {n, plural, one{# point} other{# points}}.',
    id: '{club} memimpin {league} dengan {n} poin.',
    fr: '{club} mène {league} avec {n, plural, one{# point} other{# points}}.',
  ),
  'dash.news.bigWin': (
    en: 'Biggest win of matchday {round}: {home} {score} {away}.',
    id: 'Kemenangan terbesar pekan {round}: {home} {score} {away}.',
    fr: 'Plus large victoire de la journée {round} : {home} {score} {away}.',
  ),
  'dash.news.goals': (
    en:
        'Matchday {round}: {n, plural, one{# goal} other{# goals}} in {m, plural, one{# match} other{# matches}}.',
    id: 'Pekan {round}: {n} gol dari {m} laga.',
    fr:
        'Journée {round} : {n, plural, one{# but} other{# buts}} en {m, plural, one{# match} other{# matchs}}.',
  ),
  'dash.news.winStreak': (
    en: '{club} have won {n} in a row.',
    id: '{club} menang {n} laga beruntun.',
    fr: '{club} enchaîne {n} victoires.',
  ),
  'dash.news.loseStreak': (
    en: '{club} have lost {n} in a row.',
    id: '{club} kalah {n} laga beruntun.',
    fr: '{club} reste sur {n} défaites.',
  ),
  'dash.news.empty': (
    en: 'No news yet. The season starts soon.',
    id: 'Belum ada berita. Musim segera dimulai.',
    fr: 'Pas encore d\'actualités. La saison commence bientôt.',
  ),
  'dash.inbox': (en: 'Inbox', id: 'Kotak masuk', fr: 'Messages'),

  // --- Beranda: tiket Eropa ---
  'dash.europe': (
    en: 'Race for Europe',
    id: 'Perburuan tiket Eropa',
    fr: 'Course à l\'Europe',
  ),
  'dash.europe.preseason': (
    en: 'No matches yet, so clubs are ranked by reputation.',
    id: 'Belum ada laga, jadi klub diurutkan menurut reputasi.',
    fr: 'Aucun match joué : clubs classés selon leur réputation.',
  ),
  'dash.europe.chaser': (
    en:
        '{club} are next in line, {n, plural, one{# point} other{# points}} off the last European place.',
    id: '{club} membayangi, tertinggal {n} poin dari tiket Eropa terakhir.',
    fr:
        '{club} est en embuscade, à {n, plural, one{# point} other{# points}} de la dernière place européenne.',
  ),
  'dash.europe.chaserLevel': (
    en: '{club} are level on points with the last European place.',
    id: '{club} menempel ketat, sama poin dengan tiket Eropa terakhir.',
    fr: '{club} est à égalité de points avec la dernière place européenne.',
  ),
  'dash.europe.none': (
    en: 'No top-flight league in this save.',
    id: 'Save ini tidak memuat liga divisi puncak.',
    fr: 'Aucun championnat de première division dans cette partie.',
  ),
  'common.error': (
    en: 'Error: {error}',
    id: 'Error: {error}',
    fr: 'Erreur : {error}',
  ),
  'common.noClub': (
    en: 'No club yet.',
    id: 'Belum ada klub.',
    fr: 'Pas encore de club.',
  ),

  // --- Skuad ---
  'squad.tabList': (en: 'List', id: 'Daftar', fr: 'Liste'),
  'squad.summary': (
    en: '{n, plural, one{# player} other{# players}}, average ability {ca}.',
    id: '{n} pemain, rata-rata kemampuan {ca}.',
    fr: '{n, plural, one{# joueur} other{# joueurs}}, niveau moyen {ca}.',
  ),
  'squad.tabTactics': (en: 'Tactics', id: 'Taktik', fr: 'Tactique'),
  'squad.loadFailed': (
    en: 'Could not load the squad: {error}',
    id: 'Skuad gagal dimuat: {error}',
    fr: 'Impossible de charger l\'effectif : {error}',
  ),
  'squad.playerCount': (
    en: '{n, plural, one{# player} other{# players}}',
    id: '{n} pemain',
    fr: '{n, plural, one{# joueur} other{# joueurs}}',
  ),
  'squad.changeSort': (
    en: 'Change sort',
    id: 'Ubah urutan',
    fr: 'Changer le tri',
  ),
  'squad.sortBy': (
    en: 'Sort by {field}',
    id: 'Urut {field}',
    fr: 'Trier par {field}',
  ),
  'squad.sort.ca': (en: 'ability', id: 'kemampuan', fr: 'niveau'),
  'squad.sort.condition': (en: 'condition', id: 'kondisi', fr: 'condition'),
  'squad.sort.age': (en: 'age', id: 'usia', fr: 'âge'),
  'squad.sort.value': (en: 'market value', id: 'nilai pasar', fr: 'valeur'),
  'squad.sort.name': (en: 'name', id: 'nama', fr: 'nom'),
  'squad.sort.position': (en: 'position', id: 'posisi', fr: 'poste'),
  'squad.onTransferList': (
    en: 'On the transfer list',
    id: 'Masuk daftar jual',
    fr: 'Sur la liste des transferts',
  ),

  // --- Profil pemain ---
  'player.title': (
    en: 'Player profile',
    id: 'Profil pemain',
    fr: 'Profil du joueur',
  ),
  'player.loadFailed': (
    en: 'Could not load the player: {error}',
    id: 'Pemain gagal dimuat: {error}',
    fr: 'Impossible de charger le joueur : {error}',
  ),
  'player.ageNation': (
    en: '{age} years old, {nation}',
    id: '{age} tahun, {nation}',
    fr: '{age} ans, {nation}',
  ),
  'player.forSale': (en: 'For sale', id: 'Dijual', fr: 'À vendre'),
  'player.ca': (en: 'Ability (CA)', id: 'Kemampuan (CA)', fr: 'Niveau (CA)'),
  'player.pa': (en: 'Potential (PA)', id: 'Potensi (PA)', fr: 'Potentiel (PA)'),
  'player.condition': (en: 'Condition', id: 'Kondisi', fr: 'Condition'),
  'player.morale': (en: 'Morale', id: 'Moral', fr: 'Moral'),
  'player.marketValue': (
    en: 'Market value',
    id: 'Nilai pasar',
    fr: 'Valeur marchande',
  ),
  'player.asking': (en: 'Asking price', id: 'Harga minta', fr: 'Prix demandé'),
  'player.askingRival': (
    en: 'Asking price, rival premium',
    id: 'Harga minta, premi rival',
    fr: 'Prix demandé, prime rival',
  ),
  'player.expectedWage': (
    en: 'Expected wage per year',
    id: 'Gaji diharapkan per tahun',
    fr: 'Salaire annuel attendu',
  ),
  'player.agentPrefix': (en: 'Agent ', id: 'Agen ', fr: 'Agent '),
  'player.agentStyle': (
    en: ', {style} style',
    id: ', gaya {style}',
    fr: ', style {style}',
  ),
  'player.noInterest': (
    en: 'No clubs are interested yet.',
    id: 'Belum ada klub yang berminat.',
    fr: 'Aucun club intéressé pour l\'instant.',
  ),
  'player.interestedClubs': (
    en: 'Interested clubs',
    id: 'Klub yang berminat',
    fr: 'Clubs intéressés',
  ),
  'player.interestScore': (
    en: '{level}, score {score}',
    id: '{level}, skor {score}',
    fr: '{level}, score {score}',
  ),
  'player.shortlisted': (
    en: 'Shortlisted',
    id: 'Di shortlist',
    fr: 'Dans la liste',
  ),
  'player.shortlist': (en: 'Shortlist', id: 'Shortlist', fr: 'Liste de suivi'),
  'player.unlist': (
    en: 'Remove from transfer list',
    id: 'Batalkan daftar jual',
    fr: 'Retirer de la liste',
  ),
  'player.list': (
    en: 'Add to transfer list',
    id: 'Masukkan daftar jual',
    fr: 'Mettre sur la liste',
  ),
  'player.makeOffer': (
    en: 'Make an offer',
    id: 'Ajukan tawaran',
    fr: 'Faire une offre',
  ),
  'player.windowOpen': (
    en: 'Transfer window open until {date}.',
    id: 'Bursa buka sampai {date}.',
    fr: 'Mercato ouvert jusqu\'au {date}.',
  ),
  'player.windowClosed': (
    en: 'Transfer window closed, reopens {date}.',
    id: 'Bursa tutup, buka lagi {date}.',
    fr: 'Mercato fermé, réouverture le {date}.',
  ),
  'player.offerFrom': (
    en: 'Offer from {club}',
    id: 'Tawaran {club}',
    fr: 'Offre de {club}',
  ),
  'player.feeAgreedWith': (
    en: 'Fee agreed with {club}',
    id: 'Harga disepakati dengan {club}',
    fr: 'Montant convenu avec {club}',
  ),
  'player.negotiatingWith': (
    en: 'Negotiating with {club}',
    id: 'Negosiasi dengan {club}',
    fr: 'Négociation avec {club}',
  ),
  'player.bargaining': (
    en: 'Bargaining in progress, agent patience {n}%',
    id: 'Tawar-menawar berjalan, kesabaran agen {n}%',
    fr: 'Négociation en cours, patience de l\'agent {n} %',
  ),
  'player.wagePerYear': (
    en: 'Wage per year',
    id: 'Gaji per tahun',
    fr: 'Salaire annuel',
  ),
  'player.expires': (en: 'Expires', id: 'Berakhir', fr: 'Fin'),
  'player.role': (en: 'Role', id: 'Peran', fr: 'Rôle'),

  // --- Taktik ---
  'tactics.title': (
    en: 'Tactics & Lineup',
    id: 'Taktik & Lineup',
    fr: 'Tactique et composition',
  ),
  'tactics.startingXI': (
    en: 'Starting XI',
    id: 'Sebelas pertama',
    fr: 'Onze de départ',
  ),
  'tactics.bench': (
    en: 'Substitutes ({n} of {max})',
    id: 'Cadangan ({n} dari {max})',
    fr: 'Remplaçants ({n} sur {max})',
  ),
  'tactics.reserves': (
    en: 'Reserves ({n})',
    id: 'Pemain Cadangan Lain ({n})',
    fr: 'Réservistes ({n})',
  ),
  'tactics.pickStarterFirst': (
    en: 'Pick a starter first, then tap a substitute to swap.',
    id: 'Pilih starter dulu, lalu ketuk cadangan untuk menukar.',
    fr: 'Choisissez d\'abord un titulaire, puis touchez un remplaçant.',
  ),
  'tactics.formation': (en: 'Formation', id: 'Formasi', fr: 'Formation'),
  'tactics.auto': (
    en: 'Auto pick',
    id: 'Susun otomatis',
    fr: 'Composition auto',
  ),
  'tactics.mentality': (en: 'Mentality', id: 'Mentalitas', fr: 'Mentalité'),
  'tactics.swapHint': (
    en:
        'Tap a player in the starting XI, then tap another player to swap their positions.',
    id:
        'Ketuk pemain di sebelas pertama, lalu ketuk pemain lain untuk menukar posisinya.',
    fr: 'Touchez un titulaire, puis un autre joueur pour les échanger.',
  ),
  'tactics.swapping': (
    en: 'Swapping {name}. Tap the replacement.',
    id: 'Menukar {name}. Ketuk pemain penggantinya.',
    fr: 'Échange de {name}. Touchez le remplaçant.',
  ),
  'tactics.tabIp': (
    en: 'In possession',
    id: 'Saat menguasai bola',
    fr: 'Avec ballon',
  ),
  'tactics.tabOop': (
    en: 'Out of possession',
    id: 'Saat tanpa bola',
    fr: 'Sans ballon',
  ),
  'tactics.change': (en: 'Change', id: 'Ganti', fr: 'Changer'),
  'tactics.pickFormation': (
    en: 'Choose a formation',
    id: 'Pilih formasi',
    fr: 'Choisir une formation',
  ),
  'tactics.formDesc.f442': (
    en: 'two banks of four, compact and balanced',
    id: 'dua garis empat, rapat dan seimbang',
    fr: 'deux lignes de quatre, compact et équilibré',
  ),
  'tactics.formDesc.f433': (
    en: 'attacks down the wings',
    id: 'menyerang lewat sayap',
    fr: 'attaque par les ailes',
  ),
  'tactics.formDesc.f4231': (
    en: 'a playmaker behind the striker',
    id: 'satu pengatur serangan di belakang striker',
    fr: 'un meneur derrière l\'attaquant',
  ),
  'tactics.formDesc.f352': (
    en: 'back three, wing-backs push on',
    id: 'tiga bek, bek sayap ikut naik',
    fr: 'trois défenseurs, pistons offensifs',
  ),
  'tactics.formDesc.f532': (
    en: 'back five, sit deep and counter',
    id: 'lima bek, menunggu lalu serang balik',
    fr: 'cinq défenseurs, bloc bas et contre',
  ),
  'tactics.formDesc.f451': (
    en: 'packed midfield, lone striker',
    id: 'lini tengah padat, satu ujung tombak',
    fr: 'milieu dense, un seul attaquant',
  ),
  'tactics.formDesc.f343': (
    en: 'front three, press high',
    id: 'tiga penyerang, menekan tinggi',
    fr: 'trio offensif, pressing haut',
  ),
  'tactics.ipFormation': (
    en: 'In-possession formation',
    id: 'Formasi Dalam Bola',
    fr: 'Formation avec ballon',
  ),
  'tactics.oopFormation': (
    en: 'Out-of-possession formation',
    id: 'Formasi Tanpa Bola',
    fr: 'Formation sans ballon',
  ),
  'tactics.separateOopToggle': (
    en: 'Different shape out of possession',
    id: 'Bentuk berbeda saat bertahan',
    fr: 'Dispositif différent sans ballon',
  ),
  'tactics.oopSyncedHint': (
    en: 'Following main formation ({formation})',
    id: 'Mengikuti formasi utama ({formation})',
    fr: 'Suit la formation principale ({formation})',
  ),
  'tactics.resetOopMapping': (
    en: 'Reset OOP mapping',
    id: 'Reset Pemetaan OOP',
    fr: 'Réinitialiser le placement',
  ),
  'tactics.onBallWon': (
    en: 'On winning the ball',
    id: 'Saat merebut bola',
    fr: 'À la récupération',
  ),
  'tactics.onBallLost': (
    en: 'On losing the ball',
    id: 'Saat kehilangan bola',
    fr: 'À la perte du ballon',
  ),
  'tactics.ipTrans.holdShape': (
    en: 'Hold Shape',
    id: 'Atur Bentuk',
    fr: 'Garder la forme',
  ),
  'tactics.ipTrans.counterAttack': (
    en: 'Counter-Attack',
    id: 'Serangan Balik',
    fr: 'Contre-attaque',
  ),
  'tactics.ipTransDesc.holdShape': (
    en: 'After winning the ball, organise shape and build calmly.',
    id:
        'Setelah merebut bola, tim menata posisi dan membangun serangan dengan tenang.',
    fr: 'Après la récupération, l\'équipe se réorganise et construit calmement.',
  ),
  'tactics.ipTransDesc.counterAttack': (
    en: 'After winning the ball, push forward quickly into open space.',
    id:
        'Setelah merebut bola, tim langsung mendorong bola cepat ke depan memanfaatkan ruang kosong.',
    fr: 'Après la récupération, l\'équipe se projette vite vers l\'avant.',
  ),
  'tactics.oopTrans.regroup': (en: 'Regroup', id: 'Mundur Rapi', fr: 'Repli'),
  'tactics.oopTrans.counterPress': (
    en: 'Counter-Press',
    id: 'Pressing Balik',
    fr: 'Contre-pressing',
  ),
  'tactics.oopTransDesc.regroup': (
    en: 'After losing the ball, drop back quickly into a compact block.',
    id: 'Setelah kehilangan bola, pemain segera kembali membentuk blok bertahan.',
    fr: 'À la perte du ballon, l\'équipe se replie rapidement en bloc.',
  ),
  'tactics.oopTransDesc.counterPress': (
    en: 'After losing the ball, nearby players press immediately to recover it.',
    id:
        'Setelah kehilangan bola, pemain terdekat langsung menekan untuk merebut bola secepatnya.',
    fr: 'À la perte du ballon, les joueurs proches pressent immédiatement.',
  ),
  'tactics.ipInstr.balanced': (en: 'Balanced', id: 'Seimbang', fr: 'Équilibré'),
  'tactics.ipInstr.holdPosition': (
    en: 'Hold Position',
    id: 'Jaga Posisi',
    fr: 'Garder sa position',
  ),
  'tactics.ipInstr.getForward': (
    en: 'Get Forward',
    id: 'Ikut Maju',
    fr: 'Monter',
  ),
  'tactics.ipInstr.cutInside': (
    en: 'Cut Inside',
    id: 'Masuk Tengah',
    fr: 'Repiquer dans l\'axe',
  ),
  'tactics.ipInstr.stayWide': (
    en: 'Stay Wide',
    id: 'Tetap Lebar',
    fr: 'Rester large',
  ),
  'tactics.ipInstr.playmaker': (
    en: 'Playmaker',
    id: 'Pengatur Laga',
    fr: 'Meneur de jeu',
  ),
  'tactics.ipInstrDesc.balanced': (
    en: 'Follow the standard formation shape.',
    id: 'Ikuti bentuk formasi standar.',
    fr: 'Suit la forme standard.',
  ),
  'tactics.ipInstrDesc.holdPosition': (
    en: 'Stay deeper to protect rest-defence.',
    id: 'Tetap lebih dalam menjaga rest-defense.',
    fr: 'Reste plus bas en couverture.',
  ),
  'tactics.ipInstrDesc.getForward': (
    en: 'Push higher to support attacks or overlap.',
    id: 'Naik lebih tinggi membantu serangan / overlap.',
    fr: 'Monte soutenir l\'attaque.',
  ),
  'tactics.ipInstrDesc.cutInside': (
    en: 'Move inside into the half-space or centre.',
    id: 'Bergerak masuk ke half-space / tengah.',
    fr: 'Rentre dans le demi-espace ou l\'axe.',
  ),
  'tactics.ipInstrDesc.stayWide': (
    en: 'Hug the touchline to open space.',
    id: 'Menempel garis tepi membuka ruang.',
    fr: 'Colle la ligne de touche pour ouvrir l\'espace.',
  ),
  'tactics.ipInstrDesc.playmaker': (
    en: 'Act as the team\'s central distribution hub.',
    id: 'Jadi pusat distribusi bola tim.',
    fr: 'Centre de distribution de l\'équipe.',
  ),
  'tactics.oopInstr.balanced': (
    en: 'Balanced',
    id: 'Seimbang',
    fr: 'Équilibré',
  ),
  'tactics.oopInstr.holdBlock': (
    en: 'Hold Block',
    id: 'Jaga Blok',
    fr: 'Tenir le bloc',
  ),
  'tactics.oopInstr.pressMore': (
    en: 'Press More',
    id: 'Tekan Agresif',
    fr: 'Presser davantage',
  ),
  'tactics.oopInstr.markTighter': (
    en: 'Mark Tighter',
    id: 'Tempel Ketat',
    fr: 'Marquage serré',
  ),
  'tactics.oopInstr.stayForward': (
    en: 'Stay Forward',
    id: 'Tetap di Depan',
    fr: 'Rester haut',
  ),
  'tactics.oopInstrDesc.balanced': (
    en: 'Follow the formation defensive block.',
    id: 'Ikuti blok bertahan formasi.',
    fr: 'Suit le bloc défensif.',
  ),
  'tactics.oopInstrDesc.holdBlock': (
    en: 'Focus on closing gaps and holding the line.',
    id: 'Fokus menutup celah & garis pertahanan.',
    fr: 'Ferme les espaces et tient la ligne.',
  ),
  'tactics.oopInstrDesc.pressMore': (
    en: 'Close down the opponent ball carrier aggressively.',
    id: 'Cepat mengejar pembawa bola lawan.',
    fr: 'Presse agressivement le porteur du ballon.',
  ),
  'tactics.oopInstrDesc.markTighter': (
    en: 'Mark opponents tightly in this zone.',
    id: 'Menjaga ketat lawan di zonanya.',
    fr: 'Marque l\'adversaire de près dans sa zone.',
  ),
  'tactics.oopInstrDesc.stayForward': (
    en: 'Stay higher when defending, ready to counter.',
    id: 'Tidak turun penuh saat bertahan, siap serangan balik.',
    fr: 'Reste haut sans ballon, prêt à contrer.',
  ),
  'tactics.pitchHint': (
    en: 'Tap a player on the pitch to set instructions, or tap below to swap.',
    id:
        'Ketuk pemain di lapangan untuk atur instruksi, atau ketuk di daftar bawah untuk tukar.',
    fr:
        'Touchez un joueur sur le terrain pour ses consignes, ou dans la liste pour échanger.',
  ),
  'tactics.oopSwapHint': (
    en:
        'Swapping outfield players here only changes their Out-of-Possession roles.',
    id:
        'Menukar pemain lapangan di tab ini hanya mengubah peran Out of Possession.',
    fr: 'Échanger des joueurs de champ ici ne change que leur rôle sans ballon.',
  ),
  'tactics.gkLockedOop': (
    en: 'The goalkeeper is locked to GK in Out of Possession.',
    id: 'Kiper terkunci di posisi GK saat Out of Possession.',
    fr: 'Le gardien reste fixé en GK sans ballon.',
  ),
  'tactics.playerInstructions': (
    en: 'Player Instructions',
    id: 'Instruksi Pemain',
    fr: 'Consignes individuelles',
  ),
  'tactics.inPossessionLabel': (
    en: 'In Possession (IP)',
    id: 'Saat Dalam Bola (IP)',
    fr: 'En possession (IP)',
  ),
  'tactics.outOfPossessionLabel': (
    en: 'Out of Possession (OOP)',
    id: 'Saat Tanpa Bola (OOP)',
    fr: 'Sans ballon (OOP)',
  ),
  'tactics.slotMapping': (
    en: 'IP: {ip} → OOP: {oop}',
    id: 'IP: {ip} → OOP: {oop}',
    fr: 'IP : {ip} → OOP : {oop}',
  ),
  'tactics.transitionModerate': (
    en: 'High work-rate needed',
    id: 'Perlu daya jelajah tinggi',
    fr: 'Gros volume de jeu requis',
  ),
  'tactics.transitionExtreme': (
    en: 'Transition distance too far',
    id: 'Jarak transisi terlalu jauh',
    fr: 'Distance de transition trop grande',
  ),
  'tactics.instructionTooltip': (
    en: 'Player instructions',
    id: 'Atur instruksi pemain',
    fr: 'Consignes du joueur',
  ),
  'search.title': (
    en: 'Player Search',
    id: 'Cari Pemain',
    fr: 'Recherche de joueurs',
  ),

  // --- Halaman berita ---
  'news.by': (en: 'By {name}', id: 'Oleh {name}', fr: 'Par {name}'),
  'news.illustration': (
    en: 'Illustration: {outlet}',
    id: 'Ilustrasi: {outlet}',
    fr: 'Illustration : {outlet}',
  ),
  'news.inStory': (
    en: 'Player in this story',
    id: 'Pemain dalam berita',
    fr: 'Joueur concerné',
  ),
  'news.clubs': (
    en: 'Clubs involved',
    id: 'Klub terkait',
    fr: 'Clubs concernés',
  ),
  'news.profile': (
    en:
        '{name}, {age}, plays as {pos}. Current ability {ca}, market value around {value}.',
    id:
        '{name}, {age} tahun, bermain sebagai {pos}. Kemampuannya saat ini {ca} dengan nilai pasar sekitar {value}.',
    fr:
        '{name}, {age} ans, joue au poste {pos}. Niveau actuel {ca}, valeur marchande d\'environ {value}.',
  ),
  'news.standfirst.deal': (
    en: 'Both clubs have completed the paperwork for the move.',
    id: 'Kedua klub sudah menyelesaikan administrasi transfer ini.',
    fr: 'Les deux clubs ont finalisé les formalités du transfert.',
  ),
  'news.standfirst.rumour': (
    en: 'Neither club has confirmed the report yet.',
    id: 'Kabar ini belum dikonfirmasi oleh kedua klub.',
    fr: 'Aucun des deux clubs n\'a encore confirmé l\'information.',
  ),
  'news.standfirst.offer': (
    en: 'The selling club is open to negotiations.',
    id: 'Klub pemilik pemain membuka pintu untuk negosiasi.',
    fr: 'Le club vendeur est ouvert aux discussions.',
  ),
  'news.standfirst.deadline': (
    en: 'Clubs must now make do with their squads until the next window.',
    id: 'Klub kini harus mengandalkan skuad yang ada sampai bursa berikutnya.',
    fr: 'Les clubs doivent faire avec leur effectif jusqu\'au prochain mercato.',
  ),
  'news.standfirst.league': (
    en: 'The table can change quickly; the next matchday is another test.',
    id: 'Klasemen bisa berubah cepat; pekan berikutnya jadi ujian lagi.',
    fr:
        'Le classement peut vite bouger ; la prochaine journée sera un nouveau test.',
  ),
  'news.readFull': (
    en: 'Read the full story',
    id: 'Baca berita lengkap',
    fr: 'Lire l\'article',
  ),
};
