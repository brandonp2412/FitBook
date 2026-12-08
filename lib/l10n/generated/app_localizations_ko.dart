// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class AppLocalizationsKo extends AppLocalizations {
  AppLocalizationsKo([String locale = 'ko']) : super(locale);

  @override
  String get showUpdateNotices => '업데이트 알림 표시';

  @override
  String get appTitle => 'FitBook';

  @override
  String get navDiary => '일지';

  @override
  String get navGraph => '그래프';

  @override
  String get navFood => '음식';

  @override
  String get navWeight => '체중';

  @override
  String get navError => '오류';

  @override
  String get loadDataFailed => '데이터를 불러오지 못했습니다.';

  @override
  String get settings => '설정';

  @override
  String get invalidTabSettings => '탭 설정이 올바르지 않습니다.';

  @override
  String newVersion(String version) {
    return '새 버전 $version';
  }

  @override
  String get changes => '변경 사항';

  @override
  String get searchSettings => '설정 검색...';

  @override
  String get charts => '차트';

  @override
  String get chartsSubtitle => '격자선, 영역 음영 및 곡선';

  @override
  String get chartGridlines => '차트 격자선';

  @override
  String get chartShading => '차트 영역 음영';

  @override
  String get curveSmoothness => '곡선 부드러움';

  @override
  String get chartPreview => '실시간 미리보기';

  @override
  String get appearance => '화면';

  @override
  String get appearanceSubtitle => '테마, 색상 및 그래프 표시';

  @override
  String get diary => '일지';

  @override
  String get diarySubtitle => '일일 목표, 요약 및 기록';

  @override
  String get food => '음식';

  @override
  String get foodSubtitle => '음식 단위, 필드 및 기본값';

  @override
  String get weight => '체중';

  @override
  String get weightSubtitle => '체중 단위, 목표 및 표시';

  @override
  String get tabs => '탭';

  @override
  String get tabsSubtitle => '탐색 탭 및 순서';

  @override
  String get data => '데이터';

  @override
  String get dataSubtitle => '가져오기, 내보내기 및 로컬 데이터';

  @override
  String get todayProgress => '오늘의 진행 상황';

  @override
  String get latestDay => '최근 날짜';

  @override
  String get nutritionDetails => '영양 정보';

  @override
  String loggedEntries(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count개 기록됨',
    );
    return '$_temp0';
  }

  @override
  String editEntries(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count개 기록 편집',
    );
    return '$_temp0';
  }

  @override
  String get calories => '칼로리';

  @override
  String get protein => '단백질';

  @override
  String get carbs => '탄수화물';

  @override
  String get fat => '지방';

  @override
  String get addDiaryEntry => '일지 항목 추가';

  @override
  String get noEntriesToday => '오늘 기록이 없습니다.';

  @override
  String addSearchToDiary(String search) {
    return '\"$search\"을(를) 일지에 추가';
  }

  @override
  String get tapStartLoggingFood => '탭하여 음식 기록을 시작하세요.';

  @override
  String get noMatchingDiaryEntriesTapCreate =>
      '일치하는 일지 항목이 없습니다. 탭하여 이 음식을 만들고 기록하세요.';

  @override
  String get add => '추가';

  @override
  String get quickAdd => '빠른 추가';

  @override
  String get scanBarcode => '바코드 스캔';

  @override
  String get foodLibrary => '음식 라이브러리';

  @override
  String foodLibraryCounts(int foodCount, int mealCount) {
    String _temp0 = intl.Intl.pluralLogic(
      foodCount,
      locale: localeName,
      other: '$foodCount개',
    );
    String _temp1 = intl.Intl.pluralLogic(
      mealCount,
      locale: localeName,
      other: '$mealCount개',
    );
    return '음식 $_temp0 · 식사 $_temp1';
  }

  @override
  String get recentlyUsed => '최근 사용';

  @override
  String get quickActions => '빠른 작업';

  @override
  String get addFood => '음식 추가';

  @override
  String get createMeal => '식사 만들기';

  @override
  String get noFoodYet => '아직 음식이 없습니다';

  @override
  String get noMatchingFood => '일치하는 음식이 없습니다';

  @override
  String get addFirstFoodOrMeal => '첫 음식이나 식사를 추가하여 라이브러리를 만들어 보세요.';

  @override
  String noFoodSearchMatches(String search) {
    return '“$search”과(와) 일치하는 항목이 없습니다. 검색을 지우면 모두 다시 볼 수 있습니다.';
  }

  @override
  String get clearSearch => '검색 지우기';

  @override
  String get addMeal => '식사 추가';

  @override
  String get noWeightsYet => '아직 체중 기록이 없습니다';

  @override
  String get noMatchingWeights => '일치하는 체중 기록이 없습니다';

  @override
  String get logFirstWeight => '첫 체중을 기록하여 추세를 추적해 보세요.';

  @override
  String noWeightSearchMatches(String search) {
    return '“$search”과(와) 일치하는 항목이 없습니다. 검색을 지우면 모든 기록을 볼 수 있습니다.';
  }

  @override
  String get logWeight => '체중 기록';

  @override
  String get weightTrend => '체중 추세';

  @override
  String get weightTrendSubtitle => '최근 측정값과 전체 추세';

  @override
  String get bodyWeight => '체중';

  @override
  String get options => '옵션';

  @override
  String get day => '일';

  @override
  String get today => '오늘';

  @override
  String get week => '주';

  @override
  String get month => '월';

  @override
  String get year => '년';

  @override
  String get dateRange => '날짜 범위';

  @override
  String get startDate => '시작일';

  @override
  String get stopDate => '종료일';

  @override
  String get dataPoints => '데이터 포인트';

  @override
  String get customizeFields => '필드 사용자 지정';

  @override
  String get language => '언어';

  @override
  String get languageSubtitle => 'FitBook에서 사용할 언어를 선택하세요';

  @override
  String get languageSystem => '시스템';

  @override
  String get languageEnglish => '영어';

  @override
  String get languageSpanish => '스페인어';

  @override
  String get languageFrench => '프랑스어';

  @override
  String get languageGerman => '독일어';

  @override
  String get languageItalian => '이탈리아어';

  @override
  String get languagePortugueseBrazil => '포르투갈어(브라질)';

  @override
  String get languagePortuguesePortugal => '포르투갈어(포르투갈)';

  @override
  String get languageDutch => '네덜란드어';

  @override
  String get languagePolish => '폴란드어';

  @override
  String get languageJapanese => '일본어';

  @override
  String get languageKorean => '한국어';

  @override
  String get languageChineseSimplified => '중국어(간체)';

  @override
  String get languageChineseTraditional => '중국어(번체)';

  @override
  String get languageRussian => '러시아어';

  @override
  String get languageHindi => '힌디어';

  @override
  String get languageIndonesian => '인도네시아어';

  @override
  String get languageVietnamese => '베트남어';

  @override
  String get languageThai => '태국어';

  @override
  String get languageBengali => '벵골어';

  @override
  String get languageUrdu => '우르두어';

  @override
  String get languagePersian => '페르시아어';

  @override
  String get languageMalay => '말레이어';

  @override
  String get languageUkrainian => '우크라이나어';

  @override
  String get appearanceSettings => '화면 설정';

  @override
  String get delete => '삭제';

  @override
  String get confirmDelete => '삭제 확인';

  @override
  String confirmDeleteRecords(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count개 항목을 삭제하시겠습니까? 이 작업은 되돌릴 수 없습니다.',
      one: '1개 항목을 삭제하시겠습니까? 이 작업은 되돌릴 수 없습니다.',
    );
    return '$_temp0';
  }

  @override
  String get cancel => '취소';

  @override
  String get search => '검색...';

  @override
  String get clear => '지우기';

  @override
  String get showMenu => '메뉴 표시';

  @override
  String get selectAll => '모두 선택';

  @override
  String get edit => '편집';

  @override
  String get favorite => '즐겨찾기';

  @override
  String get atLeastOneTab => '탭이 하나 이상 필요합니다';

  @override
  String get scrollableTabs => '스크롤 가능한 탭';

  @override
  String get save => '저장';

  @override
  String get themeSystem => '시스템';

  @override
  String get themeDark => '다크';

  @override
  String get themeLight => '라이트';

  @override
  String get pureBlackAmoled => '완전한 검정 (AMOLED)';

  @override
  String get pureBlackAmoledTooltip => 'AMOLED 디스플레이에서 완전한 검정을 사용합니다';

  @override
  String get systemColorScheme => '시스템 색상';

  @override
  String get systemColorSchemeTooltip => '기기의 기본 색상을 앱에 사용합니다';

  @override
  String get showImages => '이미지 표시';

  @override
  String get showImagesTooltip => '일기 및 음식 페이지에서 이미지를 선택하고 표시합니다';

  @override
  String get curveLineGraphs => '곡선 그래프';

  @override
  String get curveLineGraphsTooltip => '그래프 페이지에서 부드러운 곡선을 사용합니다';

  @override
  String get weightStatCards => '체중 통계 카드';

  @override
  String get weightStatCardsTooltip => '체중 기록을 기본 목록 대신 통계 카드 격자로 표시합니다';

  @override
  String get graphsStartAtZero => '그래프를 0에서 시작';

  @override
  String get graphsStartAtZeroTooltip => '그래프의 Y축을 항상 0에서 시작합니다';

  @override
  String get navigationAnimation => '탐색 애니메이션';

  @override
  String get animationFade => '페이드';

  @override
  String get animationZoom => '확대/축소';

  @override
  String get animationSlide => '슬라이드';

  @override
  String get animationRise => '상승';

  @override
  String get animationNone => '없음';

  @override
  String longDateFormat(String example) {
    return '긴 날짜 형식 ($example)';
  }

  @override
  String shortDateFormat(String example) {
    return '짧은 날짜 형식 ($example)';
  }

  @override
  String get diarySettings => '일기 설정';

  @override
  String get diaryUnit => '일기 단위';

  @override
  String get diarySummary => '일기 요약';

  @override
  String get diarySummaryDivision => '비율 - 현재 / 전체';

  @override
  String get diarySummaryRemaining => '남음';

  @override
  String get diarySummaryBoth => '둘 다 - 남음 (전체)';

  @override
  String get diarySummaryNone => '없음';

  @override
  String get dailyCaloriesKcal => '일일 칼로리 (kcal)';

  @override
  String get dailyProteinG => '일일 단백질 (g)';

  @override
  String get dailyFatG => '일일 지방 (g)';

  @override
  String get dailyCarbsG => '일일 탄수화물 (g)';

  @override
  String get dailyFiberG => '일일 식이섬유 (g)';

  @override
  String get automaticDailies => '일일 목표 자동 계산';

  @override
  String get automaticDailiesTooltip =>
      '체중을 기준으로 권장 일일 칼로리, 단백질, 지방 및 탄수화물을 자동 계산합니다';

  @override
  String get selectNameOnSubmit => '저장할 때 이름 선택';

  @override
  String get reminders => '알림';

  @override
  String get foodSettings => '음식 설정';

  @override
  String get foodUnit => '음식 단위';

  @override
  String get fields => '필드';

  @override
  String get favoriteNewFoods => '새 음식을 즐겨찾기에 추가';

  @override
  String get pickFields => '필드 선택';

  @override
  String get all => '전체';

  @override
  String get onlySelected => '선택한 항목만';

  @override
  String get weightSettings => '체중 설정';

  @override
  String get targetWeight => '목표 체중';

  @override
  String get positiveReinforcement => '긍정적 강화';

  @override
  String get positiveReinforcementPreview => '격려 메시지가 이렇게 표시됩니다!';

  @override
  String get dataSettings => '데이터 설정';

  @override
  String get automaticBackup => '자동 백업';

  @override
  String get shareDatabase => '데이터베이스 공유';

  @override
  String get openNotification => '알림 열기';

  @override
  String get automaticBackupsEnabled => '자동 백업이 활성화되었습니다';

  @override
  String get automaticBackupBody => 'FitBook이 매일 데이터와 이미지를 선택한 폴더에 자동으로 백업합니다.';

  @override
  String get backupSettings => '백업 설정';

  @override
  String get backupSettingsChannelDescription => '자동 백업 관련 알림';

  @override
  String get openFoodFacts => 'Open Food Facts';

  @override
  String get username => '사용자 이름';

  @override
  String get password => '비밀번호';

  @override
  String get close => '닫기';

  @override
  String get loggedIn => '로그인됨';

  @override
  String get about => '정보';

  @override
  String get version => '버전';

  @override
  String get whatsNew => '새로운 기능';

  @override
  String get author => '작성자';

  @override
  String get license => '라이선스';

  @override
  String get donate => '후원';

  @override
  String get supportProject => '이 프로젝트를 후원해 주세요';

  @override
  String get leaveReview => '리뷰 남기기';

  @override
  String get rateOnPlayStore => 'Play 스토어에서 FitBook 평가';

  @override
  String get sourceCode => '소스 코드';

  @override
  String get foods => '음식';

  @override
  String get backup => '백업';

  @override
  String get exportData => '데이터 내보내기';

  @override
  String get importData => '데이터 가져오기';

  @override
  String get failedImportData => '데이터를 가져오지 못했습니다';

  @override
  String get copyError => '오류 복사';

  @override
  String get deleteRecords => '데이터 삭제';

  @override
  String get unusedFood => '사용하지 않는 음식';

  @override
  String get database => '데이터베이스';

  @override
  String get deleteAllWeightsConfirm => '모든 체중 기록을 삭제하시겠습니까? 이 작업은 되돌릴 수 없습니다.';

  @override
  String get deleteDatabaseConfirm =>
      '데이터베이스를 삭제하시겠습니까? 이 작업은 되돌릴 수 없으며 모든 데이터가 삭제됩니다.';

  @override
  String get deleteFoodsAndDiaryConfirm =>
      '모든 음식과 일기 기록을 삭제하시겠습니까? 이 작업은 되돌릴 수 없습니다.';

  @override
  String deleteUnusedFoodsConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '사용하지 않는 음식 $count개를 삭제하시겠습니까? 이 작업은 되돌릴 수 없습니다.',
      one: '사용하지 않는 음식 1개를 삭제하시겠습니까? 이 작업은 되돌릴 수 없습니다.',
    );
    return '$_temp0';
  }

  @override
  String get deleteAllDiaryConfirm => '모든 일기 기록을 삭제하시겠습니까? 이 작업은 되돌릴 수 없습니다.';

  @override
  String get ok => '확인';

  @override
  String get replaceImage => '이미지 바꾸기';

  @override
  String get takePhoto => '사진 촬영';

  @override
  String get deleteImage => '이미지 삭제';

  @override
  String get filters => '필터';

  @override
  String get foodGroup => '식품군';

  @override
  String get exampleFruit => '과일';

  @override
  String clearFiltersCount(int count) {
    return '지우기 ($count)';
  }

  @override
  String get done => '완료';

  @override
  String get showFilters => '필터 표시';

  @override
  String get offPhotos => '사진(선택 사항)';

  @override
  String get offPhotoFront => '제품 앞면';

  @override
  String get offPhotoNutrition => '영양 성분표';

  @override
  String get offPhotoIngredients => '원재료 표시';

  @override
  String get offPhotoPackaging => '포장';

  @override
  String get offPhotosPartial => '제품을 저장했습니다. 일부 사진을 업로드하지 못했습니다.';

  @override
  String get offRetryPhotos => '사진 업로드 다시 시도';

  @override
  String get offSubmitFood => 'Open Food Facts에 제출';

  @override
  String get offSubmitLoginRequired => '제출하려면 Open Food Facts에 로그인하세요.';

  @override
  String get offSubmitBarcodeInvalid => '유효한 제품 바코드(EAN 또는 UPC)를 입력하세요.';

  @override
  String get offSubmitNameRequired => '제품 이름을 입력하세요.';

  @override
  String get offSubmitNutritionBasis => '100 g / 100 ml당 영양 성분';

  @override
  String get offSubmitInvalidValue => '0 이상의 유효한 숫자를 입력하세요.';

  @override
  String get offSubmitBrand => '브랜드(선택 사항)';

  @override
  String get offSubmitQuantity => '포장 용량(선택 사항)';

  @override
  String get offSubmitIngredients => '원재료(선택 사항)';

  @override
  String get offSubmitConfirmed => 'Open Food Facts에 제출했습니다';

  @override
  String get offSubmitBasisConflict =>
      '기존 제품의 영양 성분 기준이 다르거나 알 수 없습니다. 다른 정보만 제출하려면 영양 성분 입력란을 비워 두거나 Open Food Facts에서 전체 영양 성분표를 수정하세요.';

  @override
  String get offSubmitFailed =>
      'Open Food Facts에서 제출을 확인하지 못했습니다. 계정과 연결 상태를 확인하세요.';

  @override
  String get offSubmitReview => '공개 기여 확인';

  @override
  String get repeatEntry => '기록 반복';

  @override
  String get repeatingEntries => '반복 기록';

  @override
  String repeatingEntryFrequency(String frequency) {
    return '반복 기록 · $frequency';
  }

  @override
  String repeatOnDays(String days) {
    return '매주 $days';
  }

  @override
  String get editRepeat => '반복 기록 수정';

  @override
  String get repeatSaved => '반복 기록을 저장했습니다';

  @override
  String get repeatStopped => '반복을 중지했습니다';

  @override
  String get noRepeatingEntries => '반복 기록 없음';

  @override
  String get stopRepeating => '반복 중지';

  @override
  String get stopRepeatingConfirm => '앞으로의 반복을 중지할까요? 기존 일기 기록은 유지됩니다.';

  @override
  String repeatNextDate(String date) {
    return '다음 기록: $date';
  }

  @override
  String repeatEndDate(String date) {
    return '$date까지 반복';
  }

  @override
  String get repeatSaveFailed => '반복 기록을 저장하지 못했습니다';

  @override
  String get timeOfDay => '시간';

  @override
  String get everyDay => '매일';

  @override
  String get repeatEveryDayForYear => '앞으로 1년 동안 매일 이 기록을 생성합니다';

  @override
  String get repeatOn => '반복 요일';

  @override
  String get weekdayMon => '월';

  @override
  String get weekdayTue => '화';

  @override
  String get weekdayWed => '수';

  @override
  String get weekdayThu => '목';

  @override
  String get weekdayFri => '금';

  @override
  String get weekdaySat => '토';

  @override
  String get weekdaySun => '일';

  @override
  String get schedule => '예약';

  @override
  String get enterValidNutritionValues => '올바른 영양 값을 입력하세요';

  @override
  String get quickAddTitle => '빠른 추가';

  @override
  String get kilojoules => '킬로줄';

  @override
  String get createdDate => '생성 날짜';

  @override
  String get failedMigrations => '마이그레이션 실패';

  @override
  String get failedMigrationsDescription =>
      '데이터베이스를 만들거나 업그레이드하는 중에 문제가 발생했습니다. 먼저 다시 시도하세요. 계속 실패하면 백업을 내보내고 문제를 신고하세요. 데이터베이스를 삭제하면 기록이 지워집니다.';

  @override
  String get cannotOpenDatabase => '데이터베이스를 열 수 없습니다';

  @override
  String get cannotOpenDatabaseDescription =>
      'FitBook이 데이터베이스 파일을 열지 못해 기록을 표시할 수 없습니다. 삭제된 것은 없습니다. 파일을 읽고 쓸 수 있는지 확인한 후 다시 시도하세요. 앱을 다시 설치하거나 앱 데이터를 지우면 기록이 삭제될 수 있습니다.';

  @override
  String get databaseFile => '데이터베이스 파일';

  @override
  String get tryAgain => '다시 시도';

  @override
  String get errorMessage => '오류 메시지:';

  @override
  String get createIssue => '문제 신고';

  @override
  String get cameraPermissionRequired => '스캔하려면 카메라 권한이 필요합니다.';

  @override
  String get scanFoodBarcode => '식품 바코드 스캔';

  @override
  String get holdBarcodeInFrame => '바코드를 프레임 안에 맞춰 주세요';

  @override
  String get pinchToZoom => '손가락을 모아 확대/축소';

  @override
  String get cameraStartFailed => '카메라를 시작할 수 없습니다';

  @override
  String get editDiaryEntry => '일기 항목 편집';

  @override
  String get addFoodToDiary => '일기에 음식 추가';

  @override
  String confirmDeleteDiaryEntry(String name) {
    return '‘$name’ 항목을 삭제하시겠습니까?';
  }

  @override
  String get imageError => '이미지 오류';

  @override
  String get setImage => '이미지 설정';

  @override
  String get name => '이름';

  @override
  String get searchFoodsAndMeals => '음식 및 식사 검색...';

  @override
  String get clearSelection => '선택 지우기';

  @override
  String get barcodeNotFoundSaveToInsert => '바코드를 찾을 수 없습니다. 저장하여 추가하세요.';

  @override
  String searchOpenFoodFactsFor(String name) {
    return 'OpenFoodFacts에서 \"$name\" 검색';
  }

  @override
  String get meal => '식사';

  @override
  String get quantity => '수량';

  @override
  String get unit => '단위';

  @override
  String servingWithAmountUnit(String amount, String unit) {
    return '1회 제공량 ($amount $unit)';
  }

  @override
  String get barcode => '바코드';

  @override
  String nutritionPerAmountUnit(String nutrient, String amount, String unit) {
    return '$nutrient ($amount $unit당)';
  }

  @override
  String nutritionPerQuantityUnit(
      String nutrient, String quantity, String unit) {
    return '$nutrient ($quantity $unit당)';
  }

  @override
  String get fiber => '식이섬유';

  @override
  String get unitServing => '1회 제공량';

  @override
  String get unitGrams => '그램';

  @override
  String get unitMilliliters => '밀리리터';

  @override
  String get unitKilojoules => '킬로줄';

  @override
  String get unitCups => '컵';

  @override
  String get unitTablespoons => '큰술';

  @override
  String get unitMilligrams => '밀리그램';

  @override
  String get unitTeaspoons => '작은술';

  @override
  String get unitOunces => '온스';

  @override
  String get unitPounds => '파운드';

  @override
  String get unitKilograms => '킬로그램';

  @override
  String get unitLiters => '리터';

  @override
  String get nameConflict => '이름 충돌';

  @override
  String get replaceExistingFood => '같은 이름의 음식이 이미 있습니다. 기존 음식을 바꾸시겠습니까?';

  @override
  String get no => '아니요';

  @override
  String get yes => '예';

  @override
  String get editFood => '음식 편집';

  @override
  String confirmDeleteFood(String name) {
    return '‘$name’ 항목을 삭제하시겠습니까?';
  }

  @override
  String get caloriesKcal => '칼로리 (kcal)';

  @override
  String get kilojoulesKj => '킬로줄 (kJ)';

  @override
  String get servingSize => '1회 제공량 크기';

  @override
  String get servingUnit => '1회 제공량 단위';

  @override
  String get saveAsNewCopy => '새 복사본으로 저장';

  @override
  String get filterFoods => '음식 필터';

  @override
  String get narrowFoodsFilters => '필터를 원하는 대로 조합하여 목록을 좁히세요.';

  @override
  String get foodDetails => '음식 세부 정보';

  @override
  String get exampleFruitHint => '예: 과일';

  @override
  String get servingSizeRangeHint => '최솟값, 최댓값 또는 둘 다 설정하세요.';

  @override
  String get minimum => '최솟값';

  @override
  String get maximum => '최댓값';

  @override
  String get noMinimum => '최솟값 없음';

  @override
  String get noMaximum => '최댓값 없음';

  @override
  String get clearAll => '모두 지우기';

  @override
  String get searchOpenFoodFacts => 'Open Food Facts 검색';

  @override
  String get noMatchingProducts => '일치하는 제품이 없습니다';

  @override
  String get tryAnotherNameOrScanBarcode => '다른 이름으로 검색하거나 바코드를 스캔하세요.';

  @override
  String get enterFoodNameToSearch => '위에 식품 이름을 입력한 후 검색하세요.';

  @override
  String get submitToSearch => '검색...';

  @override
  String kcalValue(String value) {
    return '$value kcal';
  }

  @override
  String proteinGramsValue(String value) {
    return '단백질 ${value}g';
  }

  @override
  String editFoodsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count개 식품 편집',
    );
    return '$_temp0';
  }

  @override
  String get editMeal => '식사 편집';

  @override
  String get addImage => '이미지 추가';

  @override
  String get noFoodsInMeal => '이 식사에 아직 음식이 없습니다';

  @override
  String get addFoodToMealHint => '음식을 추가하여 식사를 구성해 보세요.';

  @override
  String get remove => '삭제';

  @override
  String get searchFoods => '음식 검색...';

  @override
  String get noFoodsFound => '음식을 찾을 수 없습니다';

  @override
  String nothingMatchesSearch(String search) {
    return '“$search”와 일치하는 항목이 없습니다.';
  }

  @override
  String get addFoodsToLibraryFirst => '식사에 추가하기 전에 라이브러리에 음식을 추가하세요.';

  @override
  String caloriesPer100gValue(String value) {
    return '100g당 $value kcal';
  }

  @override
  String get noDataYet => '아직 데이터가 없습니다';

  @override
  String get completePlansToViewGraphs => '몇 가지 계획을 완료하면 여기에 그래프가 표시됩니다.';

  @override
  String get value => '값';

  @override
  String get goal => '목표';

  @override
  String get notSet => '설정되지 않음';

  @override
  String get trend => '추세';

  @override
  String get smooth => '평활화';

  @override
  String pointAverage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count포인트 평균',
    );
    return '$_temp0';
  }

  @override
  String get editWeight => '체중 편집';

  @override
  String get addWeight => '체중 추가';

  @override
  String shareWeight(String value, String unit) {
    return '방금 측정한 체중은 $value $unit입니다!';
  }

  @override
  String weightWithUnit(String unit) {
    return '체중 ($unit)';
  }

  @override
  String get pleaseEnterWeight => '체중을 입력하세요';

  @override
  String get pleaseEnterValidWeight => '올바른 체중을 입력하세요';

  @override
  String get lastWeight => '이전 체중';

  @override
  String unitWithValue(String unit) {
    return '단위 ($unit)';
  }

  @override
  String keepUnitAs(String unit) {
    return '단위를 $unit로 유지';
  }

  @override
  String convertToUnit(String unit) {
    return '$unit로 변환';
  }

  @override
  String get removeImage => '이미지 제거';

  @override
  String get mealRemindersEnabled => '식사 알림이 켜졌습니다';

  @override
  String get mealRemindersEnabledBody =>
      '아직 기록하지 않았다면 아침, 점심 또는 저녁 식사를 기록하도록 알려드릴게요.';

  @override
  String get reminderSettingsChannel => '알림 설정';

  @override
  String get reminderSettingsChannelDescription => 'FitBook 식사 알림 안내';

  @override
  String get breakfastReminderTitle => '아침 식사를 기록하는 것을 잊지 마세요';

  @override
  String get breakfastRemindersChannel => '아침 식사 알림';

  @override
  String get breakfastRemindersChannelDescription => '아침 식사 기록 알림';

  @override
  String get lunchReminderTitle => '점심 식사를 기록하는 것을 잊지 마세요';

  @override
  String get lunchRemindersChannel => '점심 식사 알림';

  @override
  String get lunchRemindersChannelDescription => '점심 식사 기록 알림';

  @override
  String get dinnerReminderTitle => '저녁 식사를 기록하는 것을 잊지 마세요';

  @override
  String get dinnerRemindersChannel => '저녁 식사 알림';

  @override
  String get dinnerRemindersChannelDescription => '저녁 식사 기록 알림';

  @override
  String get reinforcementGreatJob => '잘했어요! 노력이 결실을 맺고 있어요.';

  @override
  String get reinforcementKeepItUp => '계속 이렇게 해요! 정말 훌륭하게 발전하고 있어요.';

  @override
  String get reinforcementFantastic => '멋져요! 꾸준한 노력이 결과로 나타나고 있어요.';

  @override
  String get reinforcementWellDone => '잘했어요! 목표에 한 걸음 더 가까워졌어요.';

  @override
  String get reinforcementImpressive => '대단해요! 노력이 결실을 맺고 있어요.';

  @override
  String get reinforcementAmazing => '훌륭해요! 올바른 방향으로 가고 있어요.';

  @override
  String get reinforcementBravo => '브라보! 그 꾸준함이 정말 멋져요.';

  @override
  String get reinforcementExcellent => '최고예요! 끈기가 정말 인상적이에요.';

  @override
  String get reinforcementSuperb => '멋져요! 정말 잘하고 있어요.';

  @override
  String get reinforcementIncredible => '놀라워요! 발전이 눈에 보여요.';

  @override
  String get reinforcementWayToGoKing => '역시 킹!';

  @override
  String get reinforcementYeahBuddy => '좋았어!';

  @override
  String get reinforcementThatsHowItsDone => '바로 이렇게 하는 거예요.';

  @override
  String get reinforcementEasyAsPie => '식은 죽 먹기죠.';

  @override
  String get reinforcementDoingGreat => '정말 잘하고 있어요.';

  @override
  String get reinforcementProgressNice => '오, 발전이 보이는데요? 좋아요.';

  @override
  String diarySummaryRemainingValue(String remaining, String unit) {
    return '$remaining $unit 남음';
  }

  @override
  String diarySummaryBothValue(String remaining, String target, String unit) {
    return '$remaining $unit 남음 (목표 $target $unit)';
  }

  @override
  String diarySummaryDivisionValue(String current, String target, String unit) {
    return '$current / $target $unit';
  }

  @override
  String get nutrientSugars => '당류';

  @override
  String get nutrientCholesterol => '콜레스테롤';

  @override
  String get nutrientSaturatedFat => '포화 지방';

  @override
  String get nutrientCalcium => '칼슘';

  @override
  String get nutrientIron => '철분';

  @override
  String get nutrientPotassium => '칼륨';

  @override
  String get nutrientMagnesium => '마그네슘';

  @override
  String get nutrientVitaminA => '비타민 A';

  @override
  String get nutrientVitaminC => '비타민 C';

  @override
  String get nutrientVitaminB12 => '비타민 B12';

  @override
  String get nutrientVitaminD => '비타민 D';

  @override
  String get nutrientVitaminE => '비타민 E';

  @override
  String get nutrientAddedSugar => '첨가당';

  @override
  String get nutrientNetCarbs => '순 탄수화물';

  @override
  String get nutrientWater => '수분';

  @override
  String get nutrientOmega3 => '오메가-3 지방산';

  @override
  String get nutrientOmega6 => '오메가-6 지방산';

  @override
  String get nutrientPralScore => 'PRAL 점수';

  @override
  String get nutrientTransFat => '트랜스 지방';

  @override
  String get nutrientSolubleFiber => '수용성 식이섬유';

  @override
  String get nutrientInsolubleFiber => '불용성 식이섬유';

  @override
  String get nutrientPhosphorus => '인';

  @override
  String get nutrientSodium => '나트륨';

  @override
  String get nutrientZinc => '아연';

  @override
  String get nutrientCopper => '구리';

  @override
  String get nutrientManganese => '망간';

  @override
  String get nutrientSelenium => '셀레늄';

  @override
  String get nutrientFluoride => '불소';

  @override
  String get nutrientMolybdenum => '몰리브덴';

  @override
  String get nutrientChloride => '염화물';

  @override
  String get nutrientSucrose => '자당';

  @override
  String get nutrientGlucose => '포도당';

  @override
  String get nutrientFructose => '과당';

  @override
  String get nutrientLactose => '유당';

  @override
  String get nutrientMaltose => '맥아당';

  @override
  String get nutrientGalactose => '갈락토스';

  @override
  String get nutrientStarch => '전분';

  @override
  String get nutrientSugarAlcohols => '당알코올';

  @override
  String get nutrientThiaminB1 => '티아민 (B1)';

  @override
  String get nutrientRiboflavinB2 => '리보플라빈 (B2)';

  @override
  String get nutrientNiacinB3 => '나이아신 (B3)';

  @override
  String get nutrientPantothenicAcidB5 => '판토텐산 (B5)';

  @override
  String get nutrientVitaminB6 => '비타민 B6';

  @override
  String get nutrientBiotinB7 => '비오틴 (B7)';

  @override
  String get nutrientFolateB9 => '엽산 (B9)';

  @override
  String get nutrientFolicAcid => '엽산(합성)';

  @override
  String get nutrientFoodFolate => '식품 엽산';

  @override
  String get nutrientFolateDfe => '식이 엽산 당량 (DFE)';

  @override
  String get nutrientCholine => '콜린';

  @override
  String get nutrientBetaine => '베타인';

  @override
  String get nutrientRetinol => '레티놀';

  @override
  String get nutrientBetaCarotene => '베타카로틴';

  @override
  String get nutrientAlphaCarotene => '알파카로틴';

  @override
  String get nutrientLycopene => '라이코펜';

  @override
  String get nutrientLuteinZeaxanthin => '루테인 + 제아잔틴';

  @override
  String get nutrientVitaminD2 => '비타민 D2 (에르고칼시페롤)';

  @override
  String get nutrientVitaminD3 => '비타민 D3 (콜레칼시페롤)';

  @override
  String get nutrientVitaminK => '비타민 K';

  @override
  String get nutrientDihydrophylloquinone => '디하이드로필로퀴논';

  @override
  String get nutrientMenaquinone4 => '메나퀴논-4';

  @override
  String get nutrientMonounsaturatedFat => '단일불포화지방';

  @override
  String get nutrientPolyunsaturatedFat => '다중불포화지방';

  @override
  String get nutrientAla => '알파리놀렌산 (ALA)';

  @override
  String get nutrientEpa => '에이코사펜타엔산 (EPA)';

  @override
  String get nutrientDpa => '도코사펜타엔산 (DPA)';

  @override
  String get nutrientDha => '도코사헥사엔산 (DHA)';

  @override
  String get nutrientAlanine => '알라닌';

  @override
  String get nutrientAlcohol => '알코올';

  @override
  String get nutrientArginine => '아르기닌';

  @override
  String get nutrientAsparticAcid => '아스파르트산';

  @override
  String get nutrientCystine => '시스틴';

  @override
  String get nutrientGlutamicAcid => '글루탐산';

  @override
  String get nutrientGlycine => '글리신';

  @override
  String get nutrientHistidine => '히스티딘';

  @override
  String get nutrientHydroxyproline => '하이드록시프롤린';

  @override
  String get nutrientIsoleucine => '아이소류신';

  @override
  String get nutrientLeucine => '류신';

  @override
  String get nutrientLysine => '라이신';

  @override
  String get nutrientMethionine => '메티오닌';

  @override
  String get nutrientPhenylalanine => '페닐알라닌';

  @override
  String get nutrientProline => '프롤린';

  @override
  String get nutrientSerine => '세린';

  @override
  String get nutrientThreonine => '트레오닌';

  @override
  String get nutrientTryptophan => '트립토판';

  @override
  String get nutrientTyrosine => '티로신';

  @override
  String get nutrientValine => '발린';

  @override
  String get nutrientCaffeine => '카페인';

  @override
  String get nutrientTheobromine => '테오브로민';

  @override
  String servingWeightNumber(int number) {
    return '1회 제공량 무게 $number';
  }

  @override
  String servingDescriptionNumber(int number) {
    return '1회 제공량 설명 $number';
  }

  @override
  String get calorieEquivalentWeight200 => '200 kcal 상당 무게';
}
