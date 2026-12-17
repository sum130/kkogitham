# Kkogitham (꼬깃함)

위치 기반 타임캡슐 앱. 캡슐을 남긴 장소에, 열람 가능일 이후 직접 도착해야 열린다.
iOS 17+ / SwiftUI / SwiftData / 단일 앱 타깃 `Kkogitham`, 테스트 타깃 `KkogithamTests`. 자체 서버 없음.

## 현재 상태 (바뀌면 이 섹션을 갱신)

- 개인 모드를 만드는 중.
  - 완료: 캡슐 작성, [열어보기] 판정, 지도(핀, 하단 카드, 개수 묶음, 넘겨 고르기). 이미 연 캡슐은 지도에서 숨긴다.
  - 완료: 근처 알림. 안 연 캡슐 장소를 지오펜스로 등록(같은 자리는 하나로 묶음)하고, 열람일이 지난 캡슐이 있는 장소에 들어오면 하루 한 번 알린다. 첫 캡슐 저장 후 권한 안내 시트(알림, 위치 "항상 허용")를 한 번 보여 준다.
  - 남음: 보관함 화면, 온보딩 권한 화면(위치 "사용 중에만", 알림), 알림을 눌렀을 때 해당 캡슐로 이동, 권한이 꺼져 있을 때 다시 안내.
- **용어는 '캡슐'이 기준이다.** 화면 문구와 알림에는 '캡슐'을 쓴다. 작성 화면과 보관함에 남은 '쪽지'는 아직 바꾸지 않았다. 코드 식별자는 `Note`를 그대로 쓰고, 이 문서의 '쪽지'는 캡슐과 같은 뜻이다.
- CloudKit, 공유, 유니버설 링크는 Apple Developer Program 유료 가입 후에 진행한다. 지금은 무료 Apple ID로 서명한다.
- 그래서 **iCloud, Associated Domains, Push/Remote notifications capability를 추가하지 않는다.**
- ModelContainer는 `KkogithamModelContainer.create(isCloudKitEnabled: false)`를 쓴다. CloudKit을 켤 때 이 플래그만 바꾼다.

## 빌드와 테스트

시뮬레이터 이름은 `xcrun simctl list devices available`로 확인해서 `<SIM>`을 실제 값으로 바꿔 둘 것. (예: iPhone 16)

```bash
# 빌드
xcodebuild build -project Kkogitham.xcodeproj -scheme Kkogitham \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro' -quiet

# 전체 테스트
xcodebuild test -project Kkogitham.xcodeproj -scheme Kkogitham \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro' -quiet

# 특정 테스트 클래스만
xcodebuild test -project Kkogitham.xcodeproj -scheme Kkogitham \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro' \
  -only-testing:KkogithamTests/UnlockEvaluatorTests -quiet
```

- 출력이 길면 `2>&1 | grep -E "error:|failed|TEST"` 로 줄여서 본다.
- **코드를 바꾼 뒤에는 반드시 빌드하고, 로직(Domain, ViewModel)을 바꿨으면 관련 테스트까지 돌린 뒤에 완료라고 보고한다.** 돌리지 못했으면 못 돌렸다고 말한다.
- 위치 권한, 지오펜스, 알림 동작은 시뮬레이터로 검증되지 않는다. 실기기 확인이 필요한 항목은 사용자에게 확인 방법을 적어서 넘긴다.
- 테스트 기기: 시뮬레이터는 iPhone 18 Pro, 실기기는 iPhone 17 (사용자가 직접 확인한다).

## 폴더 구조와 의존 방향

```
Kkogitham/
├─ App/            앱 진입점, 의존성 조립(DI), 딥링크 라우팅
├─ Domain/
│  ├─ Entities/    NoteState, GeofencePolicy, GeofenceTarget, LocationSample 등
│  ├─ Interfaces/  NoteRepository, LocationProviding 등 프로토콜
│  ├─ Logic/       UnlockEvaluator, GeofenceSelector, GeoMath, NoteDraftValidator (순수 로직)
│  └─ UseCases/    여러 일을 엮거나 규칙이 있을 때만 만든다
├─ Data/
│  ├─ Storage/     Note(@Model), SwiftDataNoteRepository, KkogithamModelContainer
│  ├─ Location/    LocationService, 지오펜스 등록
│  ├─ Photo/       PhotoProcessor
│  └─ Notifications, Sharing
├─ Presentation/   화면과 ViewModel (Unlock, Compose, Components ...)
├─ Debug/          #if DEBUG 전용 화면 (지오펜스 실측)
└─ KkogithamTests/
```

## 규칙

1. **Domain은 CoreLocation, CloudKit, UIKit을 import하지 않는다.** 좌표, 날짜, 정확도 같은 단순 값으로 판정한다. (Note의 SwiftData 의존만 예외)
2. Presentation은 Data 구현체를 직접 쓰지 않고 Domain의 프로토콜만 쓴다. 구현체는 App에서 조립한다.
3. UseCase는 단순 조회/삭제에는 만들지 않는다. 읽기 전용 목록은 `@Query`를 허용하고, 쓰기와 도메인 로직은 Repository를 거친다.
4. 화면 상태는 `@Observable`을 쓴다. ViewModel의 의존성 프로퍼티는 `@ObservationIgnored`.
5. 새 로직에는 단위 테스트를 같이 만든다. 위치와 저장소는 Fake를 주입한다. 테스트 이름은 `test_상황_결과` 형식.
6. 이슈 범위 밖의 리팩터링이나 파일 이동을 하지 않는다.

## 도메인 규칙

- **지오펜스는 "근처에 캡슐이 있어요" 알림을 주는 보조 수단이다.** 해금 판정은 항상 앱 안에서 `LocationProviding.requestFreshSample()` → `UnlockEvaluator`로 한다.
- 수치(알림 반경 150m, 해금 반경 50m, 정확도 30m, 샘플 유효 30초, 지오펜스 최대 18개)는 **임시값이고 `GeofencePolicy`에만 둔다.** 다른 곳에 숫자를 하드코딩하지 않는다. 실측이 쌓이면 이 파일만 고친다.
- 오래된 위치 샘플로 판정하지 않는다. (실측에서 백그라운드 샘플이 수백 m 어긋난 적이 있다)
- `unlockDate`는 "열람 가능 시작일"이며 만료가 없다. 저장할 때 로컬 00:00으로 정규화한다. 개인 쪽지는 내일부터 선택 가능하고, DEBUG 빌드에서만 오늘부터 허용하는 스위치가 있다.
- 이미 개봉한 쪽지는 다시 봉인하지 않고 위치와 무관하게 볼 수 있다.
- 입력 제한: 본문 200자, 장소명 30자, 보내는 사람 12자, 사진 1장(긴 변 2000px 이하 JPEG).

## SwiftData / CloudKit 제약 (나중에 CloudKit을 켤 것이므로 지금부터 지킨다)

- `@Model` 속성은 optional이거나 기본값이 있어야 한다. `unique` 제약을 쓰지 않는다. ID는 UUID.
- 사진은 `@Attribute(.externalStorage)`.
- 스키마를 바꾸면 기존 앱을 지우고 재설치해야 할 수 있다고 사용자에게 알린다.

## 하지 말 것

- `.xcodeproj`, Capabilities, Info 설정을 직접 고치지 않는다. 필요하면 Xcode에서 할 일을 사용자에게 안내한다.
- 새 파일이 앱 타깃에 포함되지 않는 것 같으면(빌드에서 "cannot find ... in scope") 사용자에게 Xcode에서 추가해 달라고 말한다.
- 사용자 승인 없이 `git push`, 브랜치 삭제, 강제 되돌리기를 하지 않는다.
- 개인정보: 좌표와 쪽지 본문을 로그나 분석 이벤트에 남기지 않는다. (지오펜스 실측 로그는 DEBUG 전용)

## 작업 방식

- 이슈 하나에 브랜치 하나. 브랜치 `feat/#번호-설명`, 커밋 `feat(#번호): 설명` (`fix`, `chore`, `test` 도 같은 형식).
- 큰 작업은 먼저 계획을 제시하고 승인받은 뒤 구현한다.
- 사용자와는 한국어로 대화한다. 코드 식별자와 주석 언어는 기존 파일을 따른다.
