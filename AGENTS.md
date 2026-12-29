# AGENTS.md

speakids-iOS에서 팀원과 코딩 에이전트가 함께 따르는 규칙입니다. 코드는 사람이 직접 작성하고, 에이전트는 설명과 검사를 맡습니다.

자세한 내용은 아래 문서에 있습니다. 필요한 때에만 읽습니다.

| 문서 | 읽는 때 |
|---|---|
| `docs/FeatureExample.md` | 새 기능이나 화면을 만들 때, 계층별 코드 모양을 확인할 때 |
| `docs/NetworkLayer.md` | API를 붙일 때, `Config.xcconfig`를 설정할 때 |
| `.github/ISSUE_TEMPLATE/이슈-템플릿.md`, `.github/PULL_REQUEST_TEMPLATE.md` | 이슈와 PR 본문을 쓸 때 |

## 0. 에이전트의 역할

**구현이나 리팩토링을 요청받으면** 코드를 바로 작성하지 않고 아래를 알려 줍니다.

1. 읽어야 할 파일과 `docs/FeatureExample.md`에서 따라야 할 부분
2. 만들거나 고칠 파일과 작업 순서
3. 이 작업에서 틀리기 쉬운 규칙
4. 다 만든 뒤 확인할 방법

- 예시 코드는 타입 선언이나 함수 시그니처 정도로 제한합니다. 그대로 붙여 넣으면 끝나는 전체 구현은 주지 않습니다.
- 막힌 부분을 물으면 원인과 고칠 방향을 먼저 설명합니다. 고친 코드는 요청할 때 줍니다.

**검사를 요청받으면** 규칙을 어긴 곳, 버그, 빠진 처리를 `파일:줄`, 이유, 고칠 방향과 함께 알려 줍니다.

- 수정은 사용자가 합니다.
- 2번의 빌드와 7번의 기기 확인은 에이전트가 직접 실행하고 결과를 그대로 알려 줍니다.
- 문제가 없으면 없다고 말합니다.

**직접 수정하는 경우**는 두 가지입니다.

- 사용자가 "직접 고쳐 줘", "작성해 줘"처럼 분명히 요청한 경우
- 판단이 필요 없는 반복 작업: 이름 변경, 파일 이동, 문서, 설정, 줄 맞춤

직접 수정했다면 바꾼 파일과 이유를 사용자가 PR에서 설명할 수 있을 만큼 알려 줍니다. PR에 올리는 코드는 작성자가 한 줄씩 설명할 수 있어야 합니다.

## 1. 프로젝트 정보

- SwiftUI 앱, 최소 iOS 17.0, Swift 5 언어 모드. MVVM, 기능(Feature) 단위 폴더.
- 라이브러리: Alamofire(통신), Kingfisher(이미지)
- 기본 actor 격리가 `MainActor`입니다. `@MainActor`를 붙이거나 `DispatchQueue.main`, `MainActor.run`으로 감싸지 않습니다.
- Xcode 폴더 동기화 방식입니다. 파일을 폴더에 만들면 타깃에 포함되므로 `project.pbxproj`를 수정하지 않습니다.
- `Config.xcconfig`는 git에서 제외된 파일이고 없으면 빌드가 실패합니다. 만들거나 커밋하지 않고, 없으면 사용자에게 알립니다.
- 번들 ID(`APP_BUNDLE_ID`)와 서명 팀(`DEVELOPMENT_TEAM`)은 각자의 `Config.xcconfig`에서 넣습니다. `project.pbxproj`에 팀 ID를 커밋하지 않습니다.

## 2. 빌드 확인

작업을 끝냈다고 말하기 전에 빌드가 성공하는지 확인합니다.

```bash
xcodebuild -project speakids-iOS/speakids-iOS.xcodeproj -scheme speakids-iOS -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
```

```bash
xcodebuild -project speakids-iOS/speakids-iOS.xcodeproj -scheme speakids-watchOS -destination 'generic/platform=watchOS Simulator' CODE_SIGNING_ALLOWED=NO build
```

- 워치 빌드는 워치 코드(`speakids-iOS/speakids-watchOS/`)나 워치와 같이 쓰는 파일을 고쳤을 때 확인합니다.
- 같이 쓰는 파일: `Core/Network`, `Feature/CareRecord`, `App/AppDependency.swift`, `Core/Extension/Font+.swift`, Pretendard 폰트. 이 파일들에 워치에 없는 API나 타입을 쓰면 워치 빌드가 깨집니다.
- 같이 쓰는 타입에 아이폰에서만 쓰는 기능을 더할 때는 그 파일을 고치지 않고 `Core/Extension`에 extension 파일을 따로 만듭니다. (`CareRecordServiceProtocol+.swift`)
- 같이 쓸 파일을 늘리려면 Xcode에서 그 파일의 Target Membership에 `speakids-watchOS`를 체크합니다.

테스트는 아래 명령으로 실행합니다.

```bash
xcodebuild test -project speakids-iOS/speakids-iOS.xcodeproj -scheme speakids-iOS -destination 'platform=iOS Simulator,name=iPhone 18 Pro' CODE_SIGNING_ALLOWED=NO
```

- 테스트는 `speakids-iOS/speakids-iOSTests/`에 앱과 같은 폴더 구조로 둡니다. (`Feature/Home/HomeMapperTests.swift`)
- Swift Testing(`import Testing`, `@Test`, `#expect`)을 쓰고, 앱 코드는 `@testable import speakids_iOS`로 가져옵니다.
- 파일과 타입 이름은 `<대상 타입>Tests`입니다.
- 서버에 실제로 요청하지 않습니다. Service 자리에는 테스트용 대역을 넣습니다. 앱의 `Mock<기능>Service`는 화면 확인용이므로 테스트에 쓰지 않습니다.
- 대역 이름은 역할에 맞춥니다: `Spy~`(받은 요청을 기록), `Stub~`(정해 둔 값을 반환), `Fake~`(테스트가 흐름을 직접 조종).
- 두 개 이상의 테스트 파일에서 쓰는 대역과 도우미는 `speakids-iOSTests/Support/`에 둡니다. 한 파일에서만 쓰면 그 파일 안에 `private`으로 둡니다.
- 기다려야 하는 비동기 동작은 `sleep` 대신 `Support/WaitUntil.swift`의 `waitUntil`을 씁니다.

## 3. 폴더와 이름

```
speakids-iOS/speakids-iOS/
├─ App/                 앱 진입점, RootView, AppDependency, AppRouter, Route
├─ Core/
│  ├─ Network/          공통 네트워크 레이어 (6개 파일 고정, 추가하지 않음)
│  ├─ DesignSystem/     색, 폰트, 두 기능 이상에서 쓰는 공통 컴포넌트
│  └─ Extension/        <타입>+.swift
├─ Feature/<기능>/
│  ├─ View/  ViewModel/  Model/
│  └─ Network/          Endpoint, Service, Mock Service, Mapper, DTO/
└─ Resource/            Assets.xcassets, Info.plist, 폰트
```

타입 이름에는 **기능 이름과 역할을 모두** 적습니다. (`Home`, `HomePost`처럼 역할이 빠진 이름은 쓰지 않습니다)

| 종류 | 이름 | 예 |
|---|---|---|
| 화면 | `<기능>View` | `HomeView` |
| 분리한 View | `<기능><이름>View` | `HomePostCardView` |
| ViewModel | `<기능>ViewModel` | `HomeViewModel` |
| Model | `<기능>Model`, `<기능><이름>Model` | `HomeModel`, `HomePostModel` |
| Service | `<기능>ServiceProtocol`, `<기능>Service`, `Mock<기능>Service` | `HomeService` |
| Endpoint, Mapper | `<기능>Endpoint`, `<기능>Mapper` | `HomeEndpoint` |
| DTO | `<이름>ResponseDTO`, `<이름>RequestDTO` | `HomeResponseDTO` |

- 타입·파일·에셋은 UpperCamelCase, 함수·변수·enum case는 lowerCamelCase를 씁니다.
- 약어는 `ID`, `URL`, `DTO`만 허용하고 대문자로 씁니다.
- Bool은 `is`, `has`, `can`, `should`로 시작합니다.
- API 함수: GET `fetch~`, POST `post~`/`create~`, PUT·PATCH `update~`, DELETE `delete~`
- 한 기능의 Model은 모두 `<기능>Model.swift` 한 파일에 둡니다.
- 폴더에 첫 파일을 넣을 때 그 폴더의 `.gitkeep`은 지웁니다.

## 4. 계층별 규칙

코드 모양은 `docs/FeatureExample.md`를 따릅니다.

### 의존성 주입

- `BaseService.shared`는 앱 루트(`App/SpeakidsApp.swift`)에서 `AppDependency`를 만들 때 한 번만 씁니다. 그 밖의 코드는 프로토콜(`any BaseServiceProtocol`, `any <기능>ServiceProtocol`)로 주입받습니다.
- Service와 ViewModel의 `init`에 기본값을 주지 않습니다.
- 실제 구현과 Mock은 `AppDependency(mode:)` 한 곳에서 정합니다. `mode: .mock`으로 바꾼 채 커밋하지 않습니다.
- 기능마다 `<기능>Service.swift` 맨 아래에 `extension AppDependency`를 두고 Service를 돌려주는 프로퍼티를 만듭니다. `App/AppDependency.swift`는 수정하지 않습니다.
- ViewModel은 `RootView`에서 `AppDependency`의 Service를 넣어 만듭니다. 기능 화면은 `AppDependency`를 직접 꺼내 쓰지 않습니다.

### 화면 이동

- 화면 이동은 View에서 `AppRouter`로 합니다: `push(_:)`, `pop()`, `popToRoot()`, `selectTab(_:)`. ViewModel이 `AppRouter`를 갖지 않습니다. `App/AppRouter.swift`는 수정하지 않습니다.
- 이동할 화면은 `Route`에 case로 등록하고, `RootView`의 `destinationView(for:)`에 화면을 만드는 코드를 같이 추가합니다.
- case 이름은 화면 이름에서 `View`를 뺀 lowerCamelCase입니다. 연관값에는 ID 같은 `Hashable`한 값만 넣습니다.
- 탭의 첫 화면은 `Route`가 아니라 `AppTab`과 `RootView`의 `tabContentView`에 둡니다. 탭 바는 `RootView`에만 둡니다.
- 시트와 모달은 `AppSheet`에 case로 등록하고 `router.presentSheet(_:)`, `router.dismissSheet()`을 씁니다. 화면은 `RootView`의 `sheetView(for:)`에서 만듭니다. 가운데 모달은 `isCentered`에서 `true`를 돌려줍니다.
- 기능 화면에서 `NavigationStack`, `NavigationLink`, `.sheet`, `.fullScreenCover`를 쓰지 않습니다. 문자 작성(`MessageUI`) 같은 시스템 화면만 예외로 `.sheet`를 씁니다.

### View

- 순서: 프로퍼티 → `init` → `body` → 하위 View → `private func`
- `@State`, `@FocusState`는 항상 `private`으로 선언합니다.
- ViewModel의 값을 읽어 그리기만 합니다. 네트워크 호출과 데이터 가공을 두지 않습니다.
- ViewModel을 직접 만들지 않고 `init`으로 받습니다.
- 첫 데이터 요청은 `.task`에서 합니다. 받아 오는 동안은 `SkeletonBox`나 `.skeleton(_:)`으로 자리 표시를 보여 줍니다.
- 받아 온 목록이 비어 있으면 안내 문구를 보여 줍니다. 요청이 실패한 경우에는 빈 목록 안내를 보여 주지 않습니다.
- 실패 화면을 만들지 않습니다. `ProgressView`, "다시 시도" 버튼, 화면에 고정된 에러 문구를 넣지 않습니다.
- 저장 같은 사용자 동작이나 화면에 꼭 필요한 요청이 실패하면 토스트로 알립니다. `@Environment(ToastPresenter.self)`로 받아 `show(_:)`를 호출하고, 토스트를 그리는 코드는 `RootView`에만 둡니다.
- 토스트와 빈 목록 안내 문구는 View의 `Title` enum에 둡니다.
- `#Preview`는 커밋하지 않습니다.

### ViewModel

- `@Observable final class`로 만듭니다. `ObservableObject`, `@Published`는 쓰지 않습니다.
- 순서: 공개 상태 → `private` 상태 → 의존성 → `init` → 공개 메서드 → `private` 메서드
- 받아 온 데이터는 프로퍼티로 둡니다. 하나짜리는 옵셔널, 목록은 빈 배열로 시작합니다.
- 로딩·실패 상태(`State` enum, `isLoading`, `errorMessage`)를 만들지 않습니다. 스켈레톤은 `private(set) var hasFetched = false` 하나로 정하고, 첫 요청이 끝나면 성공이든 실패든 `true`로 바꿉니다.
- 요청이 실패하면 기존 값을 그대로 둡니다.
- 실패는 반환값(`Bool`)이나 상태 값으로 View에 알립니다. 문구와 `ToastPresenter`를 ViewModel에 두지 않습니다.
- View가 읽기만 하는 값은 `private(set)`으로 선언합니다.
- `~ServiceProtocol`에만 의존합니다. `BaseService`, `Endpoint`, DTO, Mapper를 직접 쓰지 않습니다.

### Model

- 화면에서 쓰기 좋은 모양으로 만듭니다. `Decodable`을 채택하지 않고 DTO를 알지 못합니다.
- 서버에 없는 값은 기본값을 가진 `var`로 둡니다.

### Network

- 추가 순서: `DTO → Endpoint → Model → Mapper → Service → ViewModel`
- **DTO**는 서버 JSON과 1:1로 맞춥니다. `ID`, `URL` 표기는 `CodingKeys`로 맞추고, 중첩 타입은 DTO의 extension 안에 둡니다. 변환 함수를 넣지 않습니다.
- **Mapper**가 DTO와 Model 사이의 변환을 모두 맡습니다. 기능마다 `enum <기능>Mapper` 하나, 함수 이름은 전부 `static func map(_:)`입니다. 문자열을 enum이나 `URL`로 바꾸는 일, Model을 요청 DTO로 바꾸는 일도 여기서 합니다.
- **Endpoint**는 기능마다 enum을 따로 만들고 `path`, `method`만 구현합니다. `queryItems`, `body`는 필요할 때만 구현합니다.
- **Service**는 `any BaseServiceProtocol`을 주입받고 `BaseService`를 상속하지 않습니다. `Mapper.map`으로 바꾼 Model을 돌려주고 DTO를 밖으로 내보내지 않습니다.
- **Mock Service**는 같은 프로토콜을 채택하고 가짜 Model을 돌려줍니다.
- 기능 폴더에서 `import Alamofire`를 하지 않습니다.

## 5. 컴포넌트와 코드 스타일

컴포넌트 분리 기준은 **두 번 이상 쓰이는가** 하나입니다.

| 쓰이는 곳 | 만드는 방법 | 위치 |
|---|---|---|
| 한 화면에서 한 번 | `private var <이름>View` 또는 `private func <이름>View(_:)` | 그 화면 파일 안 |
| 한 기능 안에서 두 번 이상 | `struct <기능><이름>View` | `Feature/<기능>/View` |
| 두 기능 이상 | `struct <이름>View` | `Core/DesignSystem/Component/<종류>` |

- 한 번만 쓰이는 View를 미리 `struct`로 빼지 않습니다. `body`가 40줄을 넘으면 `private var`로 나눕니다.
- 새로 만들기 전에 `Core/DesignSystem`과 같은 기능 폴더에 같은 역할의 컴포넌트가 있는지 찾아봅니다.
- 파일 맨 위에 Xcode 기본 헤더 주석을 넣습니다. 작성자 이름은 사용자의 기존 파일을 따릅니다. 헤더 외의 주석은 커밋하지 않습니다.
- import는 알파벳 순으로, 애플 프레임워크를 먼저 쓰고 한 줄 띄운 뒤 서드파티를 씁니다.
- 더 상속하지 않는 클래스는 `final`, 외부에서 쓰지 않는 것은 `private`으로 선언합니다.
- 프로토콜 구현은 프로토콜마다 `extension`을 나눕니다.
- 강제 언래핑(`!`)과 강제 캐스팅(`as!`)은 쓰지 않고 `guard let`으로 빠져나옵니다.
- 한 줄이 100자를 넘거나 파라미터가 3개 이상이면 파라미터마다 줄을 바꿉니다.
- `Spacer()` 앞뒤, 프로퍼티와 `body` 사이는 한 줄 띄웁니다.
- 헤더 키, URL, 설정값은 문자열로 직접 쓰지 않고 `HeaderType`, `Endpoint`, `Info.plist`를 씁니다.
- 쓰지 않는 코드를 남기지 않습니다.

## 6. Git 협업 규칙

| 대상 | 형식 | 예 |
|---|---|---|
| 브랜치 | `<유형>/#<이슈번호>` | `feat/#2` |
| 커밋 | `<유형>: #<이슈번호> <한글 요약>` (50자 이내) | `feat: #2 로그인 API 연결` |
| 이슈 제목 | `[유형] 작업 내용` | `[Feat] 로그인 API 연결` |
| PR 제목 | `[유형/#이슈번호] 작업 내용` | `[Feat/#2] 로그인 API 연결` |

유형: `feat`(새 기능), `design`(화면·UI), `fix`(버그), `hotfix`(급한 치명적 버그), `refactor`(동작을 바꾸지 않는 구조 개선), `docs`(문서), `chore`(설정·의존성). API 연결은 `feat`에 `API` 라벨을 더합니다.

- 이슈를 먼저 만들고, 최신 `develop`에서 브랜치를 만들어 `develop`으로 PR을 보냅니다. `main`에는 직접 작업하지 않습니다.
- 아직 머지되지 않은 다른 브랜치의 코드가 필요하면 그 브랜치를 병합해 작업하고, 먼저 머지된 뒤에 PR을 엽니다.
- 서로 다른 목적의 변경은 커밋을 나눕니다. 빌드가 실패하는 상태로 커밋하지 않습니다.
- 사용자가 요청할 때만 커밋하고 푸시합니다.
- 커밋 메시지와 PR 설명에 에이전트 관련 문구(Co-Authored-By, "Generated with ..." 등)를 넣지 않습니다.
- 이슈와 PR에 작업 유형 라벨과 담당자 라벨을 지정합니다. 라벨의 첫 글자는 대문자입니다.
- 이슈와 PR 본문은 `.github`의 템플릿 구성을 그대로 씁니다. 제목을 바꾸거나 섹션을 추가하지 않고, 이슈의 "기타 사항"은 없으면 섹션을 지웁니다.
- PR의 "관련 이슈"는 `- Resolved: #이슈번호` 형식을 유지합니다. UI를 고쳤다면 "작업한 내용"에 7번의 세 기종에서 확인한 결과를 적습니다.
- 작성자를 제외한 팀원 모두를 리뷰어로 지정합니다. 충돌이 나면 리드와 관련 팀원에게 알립니다.

## 7. 기기 대응 확인

화면(View)을 만들거나 고쳤다면 아래 세 기종 시뮬레이터에서 직접 실행해 확인합니다. 빌드 성공만으로 끝내지 않습니다.

| 기종 | 확인하는 이유 |
|---|---|
| iPhone 13 mini | 가장 작은 화면 |
| iPhone 18 Pro | 기준 화면 |
| iPhone 18 Pro Max | 가장 큰 화면 |

2번의 아이폰 빌드 명령에 `-derivedDataPath build`를 더해 빌드한 뒤, 기종마다 아래를 실행합니다.

```bash
xcrun simctl boot "<기종>"
xcrun simctl bootstatus "<기종>"
xcrun simctl install "<기종>" build/Build/Products/Debug-iphonesimulator/speakids-iOS.app
xcrun simctl launch "<기종>" com.speakids.app
xcrun simctl io "<기종>" screenshot build/<기종>.png
xcrun simctl shutdown "<기종>"
```

작업한 화면까지 이동해 스크린샷을 열어 보고 확인합니다. 문제를 고쳤다면 세 기종을 다시 확인합니다.

- 잘리거나 겹치는 글자, 버튼, 이미지가 없는가
- 13 mini에서 내용이 넘치면 스크롤로 끝까지 볼 수 있는가
- Pro Max에서 한쪽으로 쏠리거나 어색하게 비는 곳이 없는가
- 노치·다이내믹 아일랜드·홈 인디케이터에 가려지는 요소가 없는가
- 입력 화면이면 키보드가 올라왔을 때 입력창과 버튼이 가려지지 않는가

## 8. 끝내기 전 확인

1. 2번의 명령으로 빌드와 테스트가 성공했는가
2. 새 타입 이름이 3번의 표와 맞는가
3. DTO와 Model에 변환 코드가 없고, 변환이 전부 Mapper에 있는가
4. 한 번만 쓰이는 View를 `struct`로 빼지 않았는가
5. 헤더 주석이 있고, 그 외 주석과 `#Preview`는 없는가
6. 화면을 건드렸다면 7번의 세 기종에서 실행해 확인했는가
7. `BaseService.shared`를 직접 쓰거나 `init`에 기본값을 준 곳이 없는가
8. 새 화면을 `Route`와 `RootView`에 등록했고, `NavigationLink` 대신 `AppRouter`로 이동하는가
9. 올리는 코드를 작성자가 직접 설명할 수 있는가
