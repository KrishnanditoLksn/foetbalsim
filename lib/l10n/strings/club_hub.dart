import 'tr_entry.dart';

/// Bagian Klub di Beranda (profil, status, ringkasan, keuangan) dan halaman
/// Keuangan (daftar gaji, anggaran transfer dan gaji).
const Map<String, Tr> clubHubStrings = {
  'club.title': (en: 'Club', id: 'Klub', fr: 'Club'),
  'club.finances': (en: 'Finances', id: 'Keuangan', fr: 'Finances'),
  'club.position': (en: 'League position', id: 'Posisi liga', fr: 'Classement'),
  'club.reputation': (en: 'Reputation', id: 'Reputasi', fr: 'Réputation'),
  'club.squadSize': (en: 'Players', id: 'Pemain', fr: 'Joueurs'),
  'club.summary': (en: 'Summary', id: 'Ringkasan', fr: 'Résumé'),
  'club.avgAge': (en: 'Average age', id: 'Usia rata-rata', fr: 'Âge moyen'),
  'club.avgRating': (
    en: 'Average rating',
    id: 'Rating rata-rata',
    fr: 'Note moyenne',
  ),
  'club.squadValue': (
    en: 'Squad value',
    id: 'Nilai skuad',
    fr: 'Valeur de l\'effectif',
  ),
  'club.stadium': (
    en: '{name} · {capacity} seats',
    id: '{name} · {capacity} kursi',
    fr: '{name} · {capacity} places',
  ),
  'club.ambition.contender': (
    en: 'Title contender',
    id: 'Pesaing gelar',
    fr: 'Prétendant au titre',
  ),
  'club.ambition.upperMid': (
    en: 'Upper table',
    id: 'Papan atas',
    fr: 'Haut de tableau',
  ),
  'club.ambition.midTable': (
    en: 'Mid table',
    id: 'Papan tengah',
    fr: 'Milieu de tableau',
  ),
  'club.ambition.survival': (
    en: 'Fighting to stay up',
    id: 'Berjuang bertahan',
    fr: 'Lutte pour le maintien',
  ),
  'club.financeHealth': (
    en: 'Financial condition',
    id: 'Kondisi keuangan',
    fr: 'Situation financière',
  ),
  'club.wageUse': (
    en: 'Wage bill {bill} of {budget} a year',
    id: 'Gaji {bill} dari {budget} per tahun',
    fr: 'Masse salariale {bill} sur {budget} par an',
  ),
  'finance.title': (en: 'Finances', id: 'Keuangan', fr: 'Finances'),
  'finance.balance': (en: 'Balance', id: 'Saldo', fr: 'Solde'),
  'finance.transferBudget': (
    en: 'Transfer budget',
    id: 'Anggaran transfer',
    fr: 'Budget transferts',
  ),
  'finance.wageBudget': (
    en: 'Wage budget',
    id: 'Anggaran gaji',
    fr: 'Budget salaires',
  ),
  'finance.budgets': (en: 'Budgets', id: 'Anggaran', fr: 'Budgets'),
  'finance.step': (en: 'Step', id: 'Langkah', fr: 'Pas'),
  'finance.transferHint': (
    en: 'Cannot go above the club balance ({balance}).',
    id: 'Tidak bisa melebihi saldo klub ({balance}).',
    fr: 'Ne peut pas dépasser le solde du club ({balance}).',
  ),
  'finance.wageHint': (
    en: 'Current wage bill {bill} a year. The budget cannot go below it.',
    id: 'Total gaji saat ini {bill} per tahun. Anggaran tidak bisa lebih rendah.',
    fr:
        'Masse salariale actuelle {bill} par an. Le budget ne peut pas descendre en dessous.',
  ),
  'finance.wages': (en: 'Player wages', id: 'Gaji pemain', fr: 'Salaires'),
  'finance.wageTotal': (
    en: '{amount} a year',
    id: '{amount} per tahun',
    fr: '{amount} par an',
  ),
  'finance.until': (
    en: 'until {date}',
    id: 'sampai {date}',
    fr: 'jusqu\'au {date}',
  ),
  'finance.noContract': (
    en: 'No contract',
    id: 'Tanpa kontrak',
    fr: 'Sans contrat',
  ),
  'finance.perYear': (en: '{amount}/yr', id: '{amount}/thn', fr: '{amount}/an'),
  'finance.increase': (en: 'Increase', id: 'Tambah', fr: 'Augmenter'),
  'finance.decrease': (en: 'Reduce', id: 'Kurangi', fr: 'Réduire'),
};
