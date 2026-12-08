// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get showUpdateNotices => 'Afficher les avis de mise à jour';

  @override
  String get appTitle => 'FitBook';

  @override
  String get navDiary => 'Journal';

  @override
  String get navGraph => 'Graphique';

  @override
  String get navFood => 'Aliments';

  @override
  String get navWeight => 'Poids';

  @override
  String get navError => 'Erreur';

  @override
  String get loadDataFailed => 'Impossible de charger ces données.';

  @override
  String get settings => 'Paramètres';

  @override
  String get invalidTabSettings => 'Configuration des onglets non valide.';

  @override
  String newVersion(String version) {
    return 'Nouvelle version $version';
  }

  @override
  String get changes => 'Nouveautés';

  @override
  String get searchSettings => 'Rechercher dans les paramètres...';

  @override
  String get charts => 'Graphiques';

  @override
  String get chartsSubtitle => 'Quadrillage, remplissage et courbes';

  @override
  String get chartGridlines => 'Quadrillage du graphique';

  @override
  String get chartShading => 'Remplissage du graphique';

  @override
  String get curveSmoothness => 'Lissage des courbes';

  @override
  String get chartPreview => 'Aperçu en direct';

  @override
  String get appearance => 'Apparence';

  @override
  String get appearanceSubtitle =>
      'Thème, couleurs et affichage des graphiques';

  @override
  String get diary => 'Journal';

  @override
  String get diarySubtitle => 'Objectifs quotidiens, résumés et suivi';

  @override
  String get food => 'Aliments';

  @override
  String get foodSubtitle => 'Unités, champs et valeurs par défaut';

  @override
  String get weight => 'Poids';

  @override
  String get weightSubtitle => 'Unités, objectifs et affichage du poids';

  @override
  String get tabs => 'Onglets';

  @override
  String get tabsSubtitle => 'Onglets de navigation et ordre';

  @override
  String get data => 'Données';

  @override
  String get dataSubtitle => 'Importation, exportation et données locales';

  @override
  String get todayProgress => 'Progression du jour';

  @override
  String get latestDay => 'Dernier jour';

  @override
  String get nutritionDetails => 'Détails nutritionnels';

  @override
  String loggedEntries(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entrées enregistrées',
      one: '1 entrée enregistrée',
      zero: 'Aucune entrée enregistrée',
    );
    return '$_temp0';
  }

  @override
  String editEntries(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Modifier $count entrées',
      one: 'Modifier 1 entrée',
    );
    return '$_temp0';
  }

  @override
  String get calories => 'Calories';

  @override
  String get protein => 'Protéines';

  @override
  String get carbs => 'Glucides';

  @override
  String get fat => 'Lipides';

  @override
  String get addDiaryEntry => 'Ajouter une entrée au journal';

  @override
  String get noEntriesToday => 'Aucune entrée aujourd’hui.';

  @override
  String addSearchToDiary(String search) {
    return 'Ajouter \"$search\" au journal';
  }

  @override
  String get tapStartLoggingFood =>
      'Touchez pour commencer à enregistrer des aliments.';

  @override
  String get noMatchingDiaryEntriesTapCreate =>
      'Aucune entrée correspondante. Touchez pour créer cet aliment et l’enregistrer.';

  @override
  String get add => 'Ajouter';

  @override
  String get quickAdd => 'Ajout rapide';

  @override
  String get scanBarcode => 'Scanner le code-barres';

  @override
  String get foodLibrary => 'Bibliothèque d’aliments';

  @override
  String foodLibraryCounts(int foodCount, int mealCount) {
    String _temp0 = intl.Intl.pluralLogic(
      foodCount,
      locale: localeName,
      other: '$foodCount aliments',
      one: '1 aliment',
    );
    String _temp1 = intl.Intl.pluralLogic(
      mealCount,
      locale: localeName,
      other: '$mealCount repas',
      one: '1 repas',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get recentlyUsed => 'Utilisés récemment';

  @override
  String get quickActions => 'Actions rapides';

  @override
  String get addFood => 'Ajouter un aliment';

  @override
  String get createMeal => 'Créer un repas';

  @override
  String get noFoodYet => 'Aucun aliment pour le moment';

  @override
  String get noMatchingFood => 'Aucun aliment correspondant';

  @override
  String get addFirstFoodOrMeal =>
      'Ajoutez votre premier aliment ou repas pour commencer à constituer votre bibliothèque.';

  @override
  String noFoodSearchMatches(String search) {
    return 'Aucun résultat pour “$search”. Effacez la recherche pour tout afficher de nouveau.';
  }

  @override
  String get clearSearch => 'Effacer la recherche';

  @override
  String get addMeal => 'Ajouter un repas';

  @override
  String get noWeightsYet => 'Aucune mesure de poids pour le moment';

  @override
  String get noMatchingWeights => 'Aucune mesure correspondante';

  @override
  String get logFirstWeight =>
      'Enregistrez votre premier poids pour commencer à suivre la tendance.';

  @override
  String noWeightSearchMatches(String search) {
    return 'Aucun résultat pour “$search”. Effacez la recherche pour voir toutes les entrées.';
  }

  @override
  String get logWeight => 'Enregistrer le poids';

  @override
  String get weightTrend => 'Évolution du poids';

  @override
  String get weightTrendSubtitle => 'Mesures récentes et tendance générale';

  @override
  String get bodyWeight => 'Poids corporel';

  @override
  String get options => 'Options';

  @override
  String get day => 'Jour';

  @override
  String get today => 'Aujourd’hui';

  @override
  String get week => 'Semaine';

  @override
  String get month => 'Mois';

  @override
  String get year => 'Année';

  @override
  String get dateRange => 'Plage de dates';

  @override
  String get startDate => 'Date de début';

  @override
  String get stopDate => 'Date de fin';

  @override
  String get dataPoints => 'Points de données';

  @override
  String get customizeFields => 'Personnaliser les champs';

  @override
  String get language => 'Langue';

  @override
  String get languageSubtitle => 'Choisissez la langue utilisée par FitBook';

  @override
  String get languageSystem => 'Système';

  @override
  String get languageEnglish => 'Anglais';

  @override
  String get languageSpanish => 'Espagnol';

  @override
  String get languageFrench => 'Français';

  @override
  String get languageGerman => 'Allemand';

  @override
  String get languageItalian => 'Italien';

  @override
  String get languagePortugueseBrazil => 'Portugais (Brésil)';

  @override
  String get languagePortuguesePortugal => 'Portugais (Portugal)';

  @override
  String get languageDutch => 'Néerlandais';

  @override
  String get languagePolish => 'Polonais';

  @override
  String get languageJapanese => 'Japonais';

  @override
  String get languageKorean => 'Coréen';

  @override
  String get languageChineseSimplified => 'Chinois (simplifié)';

  @override
  String get languageChineseTraditional => 'Chinois (traditionnel)';

  @override
  String get languageRussian => 'Russe';

  @override
  String get languageHindi => 'hindi';

  @override
  String get languageIndonesian => 'indonésien';

  @override
  String get languageVietnamese => 'Vietnamien';

  @override
  String get languageThai => 'Thaï';

  @override
  String get languageBengali => 'Bengali';

  @override
  String get languageUrdu => 'Ourdou';

  @override
  String get languagePersian => 'Persan';

  @override
  String get languageMalay => 'Malais';

  @override
  String get languageUkrainian => 'Ukrainien';

  @override
  String get appearanceSettings => 'Paramètres d’apparence';

  @override
  String get delete => 'Supprimer';

  @override
  String get confirmDelete => 'Confirmer la suppression';

  @override
  String confirmDeleteRecords(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Voulez-vous vraiment supprimer $count éléments ? Cette action est irréversible.',
      one:
          'Voulez-vous vraiment supprimer 1 élément ? Cette action est irréversible.',
    );
    return '$_temp0';
  }

  @override
  String get cancel => 'Annuler';

  @override
  String get search => 'Rechercher...';

  @override
  String get clear => 'Effacer';

  @override
  String get showMenu => 'Afficher le menu';

  @override
  String get selectAll => 'Tout sélectionner';

  @override
  String get edit => 'Modifier';

  @override
  String get favorite => 'Favori';

  @override
  String get atLeastOneTab => 'Vous devez conserver au moins un onglet';

  @override
  String get scrollableTabs => 'Onglets défilants';

  @override
  String get save => 'Enregistrer';

  @override
  String get themeSystem => 'Système';

  @override
  String get themeDark => 'Sombre';

  @override
  String get themeLight => 'Clair';

  @override
  String get pureBlackAmoled => 'Noir pur (AMOLED)';

  @override
  String get pureBlackAmoledTooltip =>
      'Utiliser du noir pur sur les écrans AMOLED';

  @override
  String get systemColorScheme => 'Palette de couleurs du système';

  @override
  String get systemColorSchemeTooltip =>
      'Utiliser la couleur principale de votre appareil dans l’application';

  @override
  String get showImages => 'Afficher les images';

  @override
  String get showImagesTooltip =>
      'Choisir et afficher des images dans le journal et les pages d’aliments';

  @override
  String get curveLineGraphs => 'Courbes lissées';

  @override
  String get curveLineGraphsTooltip =>
      'Utiliser des courbes lisses sur la page des graphiques';

  @override
  String get weightStatCards => 'Cartes de statistiques de poids';

  @override
  String get weightStatCardsTooltip =>
      'Afficher les entrées de poids sous forme de grille de cartes plutôt que dans la liste par défaut';

  @override
  String get graphsStartAtZero => 'Graphiques à partir de zéro';

  @override
  String get graphsStartAtZeroTooltip =>
      'Toujours faire commencer l’axe Y du graphique à zéro';

  @override
  String get navigationAnimation => 'Animation de navigation';

  @override
  String get animationFade => 'Fondu';

  @override
  String get animationZoom => 'Zoom';

  @override
  String get animationSlide => 'Glissement';

  @override
  String get animationRise => 'Montée';

  @override
  String get animationNone => 'Aucune';

  @override
  String longDateFormat(String example) {
    return 'Format de date long ($example)';
  }

  @override
  String shortDateFormat(String example) {
    return 'Format de date court ($example)';
  }

  @override
  String get diarySettings => 'Paramètres du journal';

  @override
  String get diaryUnit => 'Unité du journal';

  @override
  String get diarySummary => 'Résumé du journal';

  @override
  String get diarySummaryDivision => 'Division - actuel / total';

  @override
  String get diarySummaryRemaining => 'Restant';

  @override
  String get diarySummaryBoth => 'Les deux - restant (total)';

  @override
  String get diarySummaryNone => 'Aucun';

  @override
  String get dailyCaloriesKcal => 'Calories quotidiennes (kcal)';

  @override
  String get dailyProteinG => 'Protéines quotidiennes (g)';

  @override
  String get dailyFatG => 'Lipides quotidiens (g)';

  @override
  String get dailyCarbsG => 'Glucides quotidiens (g)';

  @override
  String get dailyFiberG => 'Fibres quotidiennes (g)';

  @override
  String get automaticDailies => 'Objectifs quotidiens automatiques';

  @override
  String get automaticDailiesTooltip =>
      'Calculer automatiquement les calories, protéines, lipides et glucides quotidiens recommandés à partir de votre poids';

  @override
  String get selectNameOnSubmit => 'Sélectionner le nom à l’enregistrement';

  @override
  String get reminders => 'Rappels';

  @override
  String get foodSettings => 'Paramètres des aliments';

  @override
  String get foodUnit => 'Unité des aliments';

  @override
  String get fields => 'Champs';

  @override
  String get favoriteNewFoods => 'Ajouter les nouveaux aliments aux favoris';

  @override
  String get pickFields => 'Choisir les champs';

  @override
  String get all => 'Tous';

  @override
  String get onlySelected => 'Sélection uniquement';

  @override
  String get weightSettings => 'Paramètres du poids';

  @override
  String get targetWeight => 'Poids cible';

  @override
  String get positiveReinforcement => 'Renforcement positif';

  @override
  String get positiveReinforcementPreview =>
      'Les messages encourageants s’afficheront ainsi !';

  @override
  String get dataSettings => 'Paramètres des données';

  @override
  String get automaticBackup => 'Sauvegarde automatique';

  @override
  String get shareDatabase => 'Partager la base de données';

  @override
  String get openNotification => 'Ouvrir la notification';

  @override
  String get automaticBackupsEnabled => 'Sauvegardes automatiques activées';

  @override
  String get automaticBackupBody =>
      'FitBook sauvegardera automatiquement vos données et vos images dans le dossier sélectionné chaque jour.';

  @override
  String get backupSettings => 'Paramètres de sauvegarde';

  @override
  String get backupSettingsChannelDescription =>
      'Notifications concernant les sauvegardes automatiques';

  @override
  String get openFoodFacts => 'Open Food Facts';

  @override
  String get username => 'Nom d’utilisateur';

  @override
  String get password => 'Mot de passe';

  @override
  String get close => 'Fermer';

  @override
  String get loggedIn => 'Connecté';

  @override
  String get about => 'À propos';

  @override
  String get version => 'Version';

  @override
  String get whatsNew => 'Nouveautés';

  @override
  String get author => 'Auteur';

  @override
  String get license => 'Licence';

  @override
  String get donate => 'Faire un don';

  @override
  String get supportProject => 'Aidez à soutenir ce projet';

  @override
  String get leaveReview => 'Laisser un avis';

  @override
  String get rateOnPlayStore => 'Évaluer FitBook sur le Play Store';

  @override
  String get sourceCode => 'Code source';

  @override
  String get foods => 'Aliments';

  @override
  String get backup => 'Sauvegarde';

  @override
  String get exportData => 'Exporter les données';

  @override
  String get importData => 'Importer les données';

  @override
  String get failedImportData => 'Échec de l’importation des données';

  @override
  String get copyError => 'Copier l’erreur';

  @override
  String get deleteRecords => 'Supprimer des données';

  @override
  String get unusedFood => 'Aliments inutilisés';

  @override
  String get database => 'Base de données';

  @override
  String get deleteAllWeightsConfirm =>
      'Voulez-vous vraiment supprimer toutes les entrées de poids ? Cette action est irréversible.';

  @override
  String get deleteDatabaseConfirm =>
      'Voulez-vous vraiment supprimer votre base de données ? Cette action est irréversible et supprimera toutes vos données.';

  @override
  String get deleteFoodsAndDiaryConfirm =>
      'Voulez-vous vraiment supprimer tous les aliments et toutes les entrées du journal ? Cette action est irréversible.';

  @override
  String deleteUnusedFoodsConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Voulez-vous vraiment supprimer $count aliments inutilisés ? Cette action est irréversible.',
      one:
          'Voulez-vous vraiment supprimer 1 aliment inutilisé ? Cette action est irréversible.',
    );
    return '$_temp0';
  }

  @override
  String get deleteAllDiaryConfirm =>
      'Voulez-vous vraiment supprimer toutes les entrées du journal ? Cette action est irréversible.';

  @override
  String get ok => 'OK';

  @override
  String get replaceImage => 'Remplacer l’image';

  @override
  String get takePhoto => 'Prendre une photo';

  @override
  String get deleteImage => 'Supprimer l’image';

  @override
  String get filters => 'Filtres';

  @override
  String get foodGroup => 'Groupe d’aliments';

  @override
  String get exampleFruit => 'Fruit';

  @override
  String clearFiltersCount(int count) {
    return 'Effacer ($count)';
  }

  @override
  String get done => 'Terminé';

  @override
  String get showFilters => 'Afficher les filtres';

  @override
  String get offPhotos => 'Photos (facultatif)';

  @override
  String get offPhotoFront => 'Face avant du produit';

  @override
  String get offPhotoNutrition => 'Étiquette nutritionnelle';

  @override
  String get offPhotoIngredients => 'Liste des ingrédients';

  @override
  String get offPhotoPackaging => 'Emballage';

  @override
  String get offPhotosPartial =>
      'Produit enregistré. Certaines photos n’ont pas pu être envoyées.';

  @override
  String get offRetryPhotos => 'Réessayer l’envoi des photos';

  @override
  String get offSubmitFood => 'Envoyer à Open Food Facts';

  @override
  String get offSubmitLoginRequired =>
      'Connectez-vous à Open Food Facts pour envoyer des données.';

  @override
  String get offSubmitBarcodeInvalid =>
      'Saisissez un code-barres de produit valide (EAN ou UPC).';

  @override
  String get offSubmitNameRequired => 'Saisissez le nom du produit.';

  @override
  String get offSubmitNutritionBasis =>
      'Valeurs nutritionnelles pour 100 g / 100 ml';

  @override
  String get offSubmitInvalidValue =>
      'Saisissez un nombre positif ou nul valide.';

  @override
  String get offSubmitBrand => 'Marque (facultatif)';

  @override
  String get offSubmitQuantity => 'Quantité de l’emballage (facultatif)';

  @override
  String get offSubmitIngredients => 'Ingrédients (facultatif)';

  @override
  String get offSubmitConfirmed => 'Envoyé à Open Food Facts';

  @override
  String get offSubmitBasisConflict =>
      'Le produit existant utilise une base nutritionnelle différente ou inconnue. Laissez les champs nutritionnels vides pour envoyer les autres données, ou modifiez le tableau nutritionnel complet sur Open Food Facts.';

  @override
  String get offSubmitFailed =>
      'Open Food Facts n’a pas confirmé l’envoi. Vérifiez votre compte et votre connexion.';

  @override
  String get offSubmitReview => 'Confirmer la contribution publique';

  @override
  String get repeatEntry => 'Répéter l’entrée';

  @override
  String get repeatingEntries => 'Entrées récurrentes';

  @override
  String repeatingEntryFrequency(String frequency) {
    return 'Entrée récurrente · $frequency';
  }

  @override
  String repeatOnDays(String days) {
    return 'Tous les $days';
  }

  @override
  String get editRepeat => 'Modifier l’entrée récurrente';

  @override
  String get repeatSaved => 'Entrée récurrente enregistrée';

  @override
  String get repeatStopped => 'Répétition arrêtée';

  @override
  String get noRepeatingEntries => 'Aucune entrée récurrente';

  @override
  String get stopRepeating => 'Arrêter la répétition';

  @override
  String get stopRepeatingConfirm =>
      'Arrêter les répétitions futures ? Les entrées existantes du journal seront conservées.';

  @override
  String repeatNextDate(String date) {
    return 'Prochaine entrée : $date';
  }

  @override
  String repeatEndDate(String date) {
    return 'Se répète jusqu’au $date';
  }

  @override
  String get repeatSaveFailed => 'Impossible d’enregistrer l’entrée récurrente';

  @override
  String get timeOfDay => 'Heure de la journée';

  @override
  String get everyDay => 'Tous les jours';

  @override
  String get repeatEveryDayForYear =>
      'Créer cette entrée chaque jour pendant un an';

  @override
  String get repeatOn => 'Répéter le';

  @override
  String get weekdayMon => 'Lun';

  @override
  String get weekdayTue => 'Mar';

  @override
  String get weekdayWed => 'Mer';

  @override
  String get weekdayThu => 'Jeu';

  @override
  String get weekdayFri => 'Ven';

  @override
  String get weekdaySat => 'Sam';

  @override
  String get weekdaySun => 'Dim';

  @override
  String get schedule => 'Programmer';

  @override
  String get enterValidNutritionValues =>
      'Saisissez des valeurs nutritionnelles valides';

  @override
  String get quickAddTitle => 'Ajout rapide';

  @override
  String get kilojoules => 'Kilojoules';

  @override
  String get createdDate => 'Date de création';

  @override
  String get failedMigrations => 'Échec des migrations';

  @override
  String get failedMigrationsDescription =>
      'Un problème est survenu lors de la création ou de la mise à jour de votre base de données. Réessayez d\'abord. Si l\'échec persiste, exportez une sauvegarde et signalez le problème. Supprimer la base de données efface vos enregistrements.';

  @override
  String get cannotOpenDatabase => 'Impossible d\'ouvrir votre base de données';

  @override
  String get cannotOpenDatabaseDescription =>
      'FitBook n\'a pas pu ouvrir le fichier de la base de données et ne peut donc pas afficher vos données. Rien n\'a été supprimé. Vérifiez que le fichier peut être lu et modifié, puis réessayez. Réinstaller l\'application ou effacer ses données pourrait supprimer vos enregistrements.';

  @override
  String get databaseFile => 'Fichier de la base de données';

  @override
  String get tryAgain => 'Réessayer';

  @override
  String get errorMessage => 'Message d’erreur :';

  @override
  String get createIssue => 'Créer un ticket';

  @override
  String get cameraPermissionRequired =>
      'L’autorisation d’utiliser la caméra est requise pour scanner.';

  @override
  String get scanFoodBarcode => 'Scanner le code-barres d’un aliment';

  @override
  String get holdBarcodeInFrame =>
      'Maintenez le code-barres à l’intérieur du cadre';

  @override
  String get pinchToZoom => 'Pincez pour zoomer';

  @override
  String get cameraStartFailed => 'Impossible de démarrer la caméra';

  @override
  String get editDiaryEntry => 'Modifier l’entrée du journal';

  @override
  String get addFoodToDiary => 'Ajouter un aliment au journal';

  @override
  String confirmDeleteDiaryEntry(String name) {
    return 'Voulez-vous vraiment supprimer $name ?';
  }

  @override
  String get imageError => 'Erreur d’image';

  @override
  String get setImage => 'Définir l’image';

  @override
  String get name => 'Nom';

  @override
  String get searchFoodsAndMeals => 'Rechercher des aliments et des repas...';

  @override
  String get clearSelection => 'Effacer la sélection';

  @override
  String get barcodeNotFoundSaveToInsert =>
      'Code-barres introuvable. Enregistrez pour l’ajouter.';

  @override
  String searchOpenFoodFactsFor(String name) {
    return 'Rechercher « $name » sur OpenFoodFacts';
  }

  @override
  String get meal => 'Repas';

  @override
  String get quantity => 'Quantité';

  @override
  String get unit => 'Unité';

  @override
  String servingWithAmountUnit(String amount, String unit) {
    return 'Portion ($amount $unit)';
  }

  @override
  String get barcode => 'Code-barres';

  @override
  String nutritionPerAmountUnit(String nutrient, String amount, String unit) {
    return '$nutrient (pour $amount $unit)';
  }

  @override
  String nutritionPerQuantityUnit(
      String nutrient, String quantity, String unit) {
    return '$nutrient pour $quantity $unit';
  }

  @override
  String get fiber => 'Fibres';

  @override
  String get unitServing => 'Portion';

  @override
  String get unitGrams => 'Grammes';

  @override
  String get unitMilliliters => 'Millilitres';

  @override
  String get unitKilojoules => 'Kilojoules';

  @override
  String get unitCups => 'Tasses';

  @override
  String get unitTablespoons => 'Cuillères à soupe';

  @override
  String get unitMilligrams => 'Milligrammes';

  @override
  String get unitTeaspoons => 'Cuillères à café';

  @override
  String get unitOunces => 'Onces';

  @override
  String get unitPounds => 'Livres';

  @override
  String get unitKilograms => 'Kilogrammes';

  @override
  String get unitLiters => 'Litres';

  @override
  String get nameConflict => 'Conflit de nom';

  @override
  String get replaceExistingFood =>
      'Un aliment porte déjà ce nom. Voulez-vous remplacer l’ancien ?';

  @override
  String get no => 'Non';

  @override
  String get yes => 'Oui';

  @override
  String get editFood => 'Modifier l’aliment';

  @override
  String confirmDeleteFood(String name) {
    return 'Voulez-vous vraiment supprimer $name ?';
  }

  @override
  String get caloriesKcal => 'Calories (kcal)';

  @override
  String get kilojoulesKj => 'Kilojoules (kJ)';

  @override
  String get servingSize => 'Taille de portion';

  @override
  String get servingUnit => 'Unité de portion';

  @override
  String get saveAsNewCopy => 'Enregistrer comme nouvelle copie';

  @override
  String get filterFoods => 'Filtrer les aliments';

  @override
  String get narrowFoodsFilters =>
      'Affinez la liste avec la combinaison de filtres de votre choix.';

  @override
  String get foodDetails => 'Détails de l’aliment';

  @override
  String get exampleFruitHint => 'ex. Fruit';

  @override
  String get servingSizeRangeHint =>
      'Définissez un minimum, un maximum ou les deux.';

  @override
  String get minimum => 'Minimum';

  @override
  String get maximum => 'Maximum';

  @override
  String get noMinimum => 'Aucun minimum';

  @override
  String get noMaximum => 'Aucun maximum';

  @override
  String get clearAll => 'Tout effacer';

  @override
  String get searchOpenFoodFacts => 'Rechercher dans Open Food Facts';

  @override
  String get noMatchingProducts => 'Aucun produit correspondant';

  @override
  String get tryAnotherNameOrScanBarcode =>
      'Essayez un autre nom ou scannez un code-barres.';

  @override
  String get enterFoodNameToSearch =>
      'Saisissez le nom d’un aliment ci-dessus, puis lancez la recherche.';

  @override
  String get submitToSearch => 'Lancer la recherche...';

  @override
  String kcalValue(String value) {
    return '$value kcal';
  }

  @override
  String proteinGramsValue(String value) {
    return '$value g de protéines';
  }

  @override
  String editFoodsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Modifier $count aliments',
      one: 'Modifier 1 aliment',
    );
    return '$_temp0';
  }

  @override
  String get editMeal => 'Modifier le repas';

  @override
  String get addImage => 'Ajouter une image';

  @override
  String get noFoodsInMeal => 'Aucun aliment dans ce repas pour le moment';

  @override
  String get addFoodToMealHint =>
      'Ajoutez un aliment pour commencer à composer ce repas.';

  @override
  String get remove => 'Retirer';

  @override
  String get searchFoods => 'Rechercher des aliments...';

  @override
  String get noFoodsFound => 'Aucun aliment trouvé';

  @override
  String nothingMatchesSearch(String search) {
    return 'Aucun résultat pour « $search ».';
  }

  @override
  String get addFoodsToLibraryFirst =>
      'Ajoutez des aliments à votre bibliothèque avant de les ajouter à un repas.';

  @override
  String caloriesPer100gValue(String value) {
    return '$value kcal / 100 g';
  }

  @override
  String get noDataYet => 'Aucune donnée pour le moment';

  @override
  String get completePlansToViewGraphs =>
      'Terminez quelques plans pour afficher des graphiques ici.';

  @override
  String get value => 'Valeur';

  @override
  String get goal => 'Objectif';

  @override
  String get notSet => 'Non défini';

  @override
  String get trend => 'Tendance';

  @override
  String get smooth => 'Lissage';

  @override
  String pointAverage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Moyenne sur $count points',
      one: 'Moyenne sur 1 point',
    );
    return '$_temp0';
  }

  @override
  String get editWeight => 'Modifier le poids';

  @override
  String get addWeight => 'Ajouter un poids';

  @override
  String shareWeight(String value, String unit) {
    return 'Je viens de me peser : $value $unit !';
  }

  @override
  String weightWithUnit(String unit) {
    return 'Poids ($unit)';
  }

  @override
  String get pleaseEnterWeight => 'Saisissez le poids';

  @override
  String get pleaseEnterValidWeight => 'Saisissez un poids valide';

  @override
  String get lastWeight => 'Dernier poids';

  @override
  String unitWithValue(String unit) {
    return 'Unité ($unit)';
  }

  @override
  String keepUnitAs(String unit) {
    return 'Conserver l’unité en $unit';
  }

  @override
  String convertToUnit(String unit) {
    return 'Convertir en $unit';
  }

  @override
  String get removeImage => 'Retirer l’image';

  @override
  String get mealRemindersEnabled => 'Rappels de repas activés';

  @override
  String get mealRemindersEnabledBody =>
      'Nous vous rappellerons d’enregistrer le petit-déjeuner, le déjeuner ou le dîner si vous ne l’avez pas encore fait.';

  @override
  String get reminderSettingsChannel => 'Paramètres des rappels';

  @override
  String get reminderSettingsChannelDescription =>
      'Notifications concernant les rappels FitBook';

  @override
  String get breakfastReminderTitle =>
      'N’oubliez pas d’enregistrer le petit-déjeuner';

  @override
  String get breakfastRemindersChannel => 'Rappels du petit-déjeuner';

  @override
  String get breakfastRemindersChannelDescription =>
      'Rappels pour enregistrer le petit-déjeuner';

  @override
  String get lunchReminderTitle => 'N’oubliez pas d’enregistrer le déjeuner';

  @override
  String get lunchRemindersChannel => 'Rappels du déjeuner';

  @override
  String get lunchRemindersChannelDescription =>
      'Rappels pour enregistrer le déjeuner';

  @override
  String get dinnerReminderTitle => 'N’oubliez pas d’enregistrer le dîner';

  @override
  String get dinnerRemindersChannel => 'Rappels du dîner';

  @override
  String get dinnerRemindersChannelDescription =>
      'Rappels pour enregistrer le dîner';

  @override
  String get reinforcementGreatJob =>
      'Bravo ! Tes efforts portent leurs fruits.';

  @override
  String get reinforcementKeepItUp =>
      'Continue comme ça ! Tu progresses vraiment bien.';

  @override
  String get reinforcementFantastic =>
      'Fantastique ! Ta constance donne des résultats.';

  @override
  String get reinforcementWellDone =>
      'Bien joué ! Tu te rapproches encore de ton objectif.';

  @override
  String get reinforcementImpressive =>
      'Impressionnant ! Tes efforts portent leurs fruits.';

  @override
  String get reinforcementAmazing => 'Incroyable ! Tu es sur la bonne voie.';

  @override
  String get reinforcementBravo => 'Bravo ! Ton engagement est remarquable.';

  @override
  String get reinforcementExcellent =>
      'Excellent ! Ta persévérance est inspirante.';

  @override
  String get reinforcementSuperb => 'Superbe ! Tu fais un travail remarquable.';

  @override
  String get reinforcementIncredible => 'Incroyable ! Tes progrès se voient.';

  @override
  String get reinforcementWayToGoKing => 'Bien joué, champion !';

  @override
  String get reinforcementYeahBuddy => 'Ouais, mon pote !';

  @override
  String get reinforcementThatsHowItsDone => 'C’est comme ça qu’on fait.';

  @override
  String get reinforcementEasyAsPie => 'Facile comme tout.';

  @override
  String get reinforcementDoingGreat => 'Tu t’en sors super bien.';

  @override
  String get reinforcementProgressNice =>
      'C’est du progrès que je vois ? Pas mal.';

  @override
  String diarySummaryRemainingValue(String remaining, String unit) {
    return 'Il reste $remaining $unit';
  }

  @override
  String diarySummaryBothValue(String remaining, String target, String unit) {
    return 'Il reste $remaining $unit ($target $unit)';
  }

  @override
  String diarySummaryDivisionValue(String current, String target, String unit) {
    return '$current / $target $unit';
  }

  @override
  String get nutrientSugars => 'Sucres';

  @override
  String get nutrientCholesterol => 'Cholestérol';

  @override
  String get nutrientSaturatedFat => 'Graisses saturées';

  @override
  String get nutrientCalcium => 'Calcium';

  @override
  String get nutrientIron => 'Fer';

  @override
  String get nutrientPotassium => 'Potassium';

  @override
  String get nutrientMagnesium => 'Magnésium';

  @override
  String get nutrientVitaminA => 'Vitamine A';

  @override
  String get nutrientVitaminC => 'Vitamine C';

  @override
  String get nutrientVitaminB12 => 'Vitamine B12';

  @override
  String get nutrientVitaminD => 'Vitamine D';

  @override
  String get nutrientVitaminE => 'Vitamine E';

  @override
  String get nutrientAddedSugar => 'Sucres ajoutés';

  @override
  String get nutrientNetCarbs => 'Glucides nets';

  @override
  String get nutrientWater => 'Eau';

  @override
  String get nutrientOmega3 => 'Acides gras oméga-3';

  @override
  String get nutrientOmega6 => 'Acides gras oméga-6';

  @override
  String get nutrientPralScore => 'Score PRAL';

  @override
  String get nutrientTransFat => 'Graisses trans';

  @override
  String get nutrientSolubleFiber => 'Fibres solubles';

  @override
  String get nutrientInsolubleFiber => 'Fibres insolubles';

  @override
  String get nutrientPhosphorus => 'Phosphore';

  @override
  String get nutrientSodium => 'Sodium';

  @override
  String get nutrientZinc => 'Zinc';

  @override
  String get nutrientCopper => 'Cuivre';

  @override
  String get nutrientManganese => 'Manganèse';

  @override
  String get nutrientSelenium => 'Sélénium';

  @override
  String get nutrientFluoride => 'Fluorure';

  @override
  String get nutrientMolybdenum => 'Molybdène';

  @override
  String get nutrientChloride => 'Chlorure';

  @override
  String get nutrientSucrose => 'Saccharose';

  @override
  String get nutrientGlucose => 'Glucose';

  @override
  String get nutrientFructose => 'Fructose';

  @override
  String get nutrientLactose => 'Lactose';

  @override
  String get nutrientMaltose => 'Maltose';

  @override
  String get nutrientGalactose => 'Galactose';

  @override
  String get nutrientStarch => 'Amidon';

  @override
  String get nutrientSugarAlcohols => 'Polyols';

  @override
  String get nutrientThiaminB1 => 'Thiamine (B1)';

  @override
  String get nutrientRiboflavinB2 => 'Riboflavine (B2)';

  @override
  String get nutrientNiacinB3 => 'Niacine (B3)';

  @override
  String get nutrientPantothenicAcidB5 => 'Acide pantothénique (B5)';

  @override
  String get nutrientVitaminB6 => 'Vitamine B6';

  @override
  String get nutrientBiotinB7 => 'Biotine (B7)';

  @override
  String get nutrientFolateB9 => 'Folates (B9)';

  @override
  String get nutrientFolicAcid => 'Acide folique';

  @override
  String get nutrientFoodFolate => 'Folates alimentaires';

  @override
  String get nutrientFolateDfe => 'Équivalents de folates alimentaires (DFE)';

  @override
  String get nutrientCholine => 'Choline';

  @override
  String get nutrientBetaine => 'Bétaïne';

  @override
  String get nutrientRetinol => 'Rétinol';

  @override
  String get nutrientBetaCarotene => 'Bêta-carotène';

  @override
  String get nutrientAlphaCarotene => 'Alpha-carotène';

  @override
  String get nutrientLycopene => 'Lycopène';

  @override
  String get nutrientLuteinZeaxanthin => 'Lutéine + zéaxanthine';

  @override
  String get nutrientVitaminD2 => 'Vitamine D2 (ergocalciférol)';

  @override
  String get nutrientVitaminD3 => 'Vitamine D3 (cholécalciférol)';

  @override
  String get nutrientVitaminK => 'Vitamine K';

  @override
  String get nutrientDihydrophylloquinone => 'Dihydrophylloquinone';

  @override
  String get nutrientMenaquinone4 => 'Ménaquinone-4';

  @override
  String get nutrientMonounsaturatedFat => 'Graisses mono-insaturées';

  @override
  String get nutrientPolyunsaturatedFat => 'Graisses polyinsaturées';

  @override
  String get nutrientAla => 'Acide alpha-linolénique (ALA)';

  @override
  String get nutrientEpa => 'Acide eicosapentaénoïque (EPA)';

  @override
  String get nutrientDpa => 'Acide docosapentaénoïque (DPA)';

  @override
  String get nutrientDha => 'Acide docosahexaénoïque (DHA)';

  @override
  String get nutrientAlanine => 'Alanine';

  @override
  String get nutrientAlcohol => 'Alcool';

  @override
  String get nutrientArginine => 'Arginine';

  @override
  String get nutrientAsparticAcid => 'Acide aspartique';

  @override
  String get nutrientCystine => 'Cystine';

  @override
  String get nutrientGlutamicAcid => 'Acide glutamique';

  @override
  String get nutrientGlycine => 'Glycine';

  @override
  String get nutrientHistidine => 'Histidine';

  @override
  String get nutrientHydroxyproline => 'Hydroxyproline';

  @override
  String get nutrientIsoleucine => 'Isoleucine';

  @override
  String get nutrientLeucine => 'Leucine';

  @override
  String get nutrientLysine => 'Lysine';

  @override
  String get nutrientMethionine => 'Méthionine';

  @override
  String get nutrientPhenylalanine => 'Phénylalanine';

  @override
  String get nutrientProline => 'Proline';

  @override
  String get nutrientSerine => 'Sérine';

  @override
  String get nutrientThreonine => 'Thréonine';

  @override
  String get nutrientTryptophan => 'Tryptophane';

  @override
  String get nutrientTyrosine => 'Tyrosine';

  @override
  String get nutrientValine => 'Valine';

  @override
  String get nutrientCaffeine => 'Caféine';

  @override
  String get nutrientTheobromine => 'Théobromine';

  @override
  String servingWeightNumber(int number) {
    return 'Poids de portion $number';
  }

  @override
  String servingDescriptionNumber(int number) {
    return 'Description de portion $number';
  }

  @override
  String get calorieEquivalentWeight200 => 'Poids équivalent à 200 kcal';
}
