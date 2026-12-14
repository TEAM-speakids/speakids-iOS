# 기준 구현

새 기능은 아래 모양을 그대로 따릅니다. 기능 이름 `Home`과 필드는 예시입니다. 사람이 직접 작성할 때 보고 따라 쓰는 기준이고, 에이전트가 검사할 때의 기준이기도 합니다. 지켜야 할 규칙은 `AGENTS.md`의 4번에 있습니다.

## DTO: `Feature/Home/Network/DTO/HomeResponseDTO.swift`

```swift
struct HomeResponseDTO: Decodable {
    let userID: Int
    let nickname: String
    let posts: [Post]

    enum CodingKeys: String, CodingKey {
        case userID = "userId"
        case nickname
        case posts
    }
}

extension HomeResponseDTO {
    struct Post: Decodable {
        let postID: Int
        let title: String

        enum CodingKeys: String, CodingKey {
            case postID = "postId"
            case title
        }
    }
}
```

## Endpoint: `Feature/Home/Network/HomeEndpoint.swift`

```swift
enum HomeEndpoint {
    case fetchHome
    case deletePost(postID: Int)
}

extension HomeEndpoint: Endpoint {
    var path: String {
        switch self {
        case .fetchHome:
            return "/home"
        case .deletePost(let postID):
            return "/posts/\(postID)"
        }
    }

    var method: HTTPMethod {
        switch self {
        case .fetchHome:
            return .get
        case .deletePost:
            return .delete
        }
    }
}
```

## Model: `Feature/Home/Model/HomeModel.swift`

```swift
struct HomeModel {
    let userID: Int
    let nickname: String
    let posts: [HomePostModel]
}

struct HomePostModel: Identifiable {
    let id: Int
    let title: String
    var isBookmarked = false
}
```

## Mapper: `Feature/Home/Network/HomeMapper.swift`

```swift
enum HomeMapper {
    static func map(_ dto: HomeResponseDTO) -> HomeModel {
        HomeModel(
            userID: dto.userID,
            nickname: dto.nickname,
            posts: dto.posts.map { map($0) }
        )
    }

    private static func map(_ dto: HomeResponseDTO.Post) -> HomePostModel {
        HomePostModel(id: dto.postID, title: dto.title)
    }
}
```

## Service: `Feature/Home/Network/HomeService.swift`

```swift
protocol HomeServiceProtocol {
    func fetchHome() async throws -> HomeModel
    func deletePost(postID: Int) async throws
}

final class HomeService {
    private let baseService: any BaseServiceProtocol

    init(baseService: any BaseServiceProtocol) {
        self.baseService = baseService
    }
}

extension HomeService: HomeServiceProtocol {
    func fetchHome() async throws -> HomeModel {
        let response: HomeResponseDTO = try await baseService.request(HomeEndpoint.fetchHome)
        return HomeMapper.map(response)
    }

    func deletePost(postID: Int) async throws {
        try await baseService.request(HomeEndpoint.deletePost(postID: postID))
    }
}

extension AppDependency {
    var homeService: any HomeServiceProtocol {
        switch mode {
        case .live:
            return HomeService(baseService: baseService)
        case .mock:
            return MockHomeService()
        }
    }
}
```

## Mock Service: `Feature/Home/Network/MockHomeService.swift`

```swift
struct MockHomeService {}

extension MockHomeService: HomeServiceProtocol {
    func fetchHome() async throws -> HomeModel {
        HomeModel(
            userID: 1,
            nickname: "솝트",
            posts: [
                HomePostModel(id: 1, title: "첫 번째 글"),
                HomePostModel(id: 2, title: "두 번째 글")
            ]
        )
    }

    func deletePost(postID: Int) async throws {}
}
```

## ViewModel: `Feature/Home/ViewModel/HomeViewModel.swift`

```swift
import Observation

@Observable
final class HomeViewModel {
    private(set) var home: HomeModel?

    private let service: any HomeServiceProtocol

    init(service: any HomeServiceProtocol) {
        self.service = service
    }

    func fetchHome() async {
        guard let home = try? await service.fetchHome() else { return }
        self.home = home
    }
}
```

## View: `Feature/Home/View/HomeView.swift`

```swift
import SwiftUI

struct HomeView: View {
    @State private var viewModel: HomeViewModel

    init(viewModel: HomeViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        List(viewModel.home?.posts ?? []) { post in
            Text(post.title)
        }
        .task {
            await viewModel.fetchHome()
        }
    }
}
```

## 화면 등록과 이동: `App/Route.swift`, `App/RootView.swift`

화면을 새로 만들면 `Route`에 case를 추가하고, `RootView`의 `destinationView(for:)`에서 그 화면을 만듭니다. ViewModel은 여기서 `AppDependency`의 Service를 넣어 만듭니다. 탭의 첫 화면(`HomeView`, `BriefingView`, `ChildListView`)은 `Route`에 넣지 않고 `RootView`의 `tabContentView`에 둡니다.

```swift
enum Route: Hashable {
    case postDetail(postID: Int)
}
```

```swift
struct RootView: View {
    @Environment(AppRouter.self) private var router
    @Environment(AppDependency.self) private var dependency

    var body: some View {
        @Bindable var router = router

        NavigationStack(path: $router.path) {
            tabContentView
                .safeAreaInset(edge: .bottom) {
                    tabBarView
                }
                .navigationDestination(for: Route.self) { route in
                    destinationView(for: route)
                }
        }
    }

    @ViewBuilder
    private var tabContentView: some View {
        switch router.selectedTab {
        case .home:
            HomeView(viewModel: HomeViewModel(service: dependency.homeService))
        case .briefing:
            BriefingView()
        case .childList:
            ChildListView()
        }
    }

    @ViewBuilder
    private func destinationView(for route: Route) -> some View {
        switch route {
        case .postDetail(let postID):
            PostDetailView(
                viewModel: PostDetailViewModel(
                    postID: postID,
                    service: dependency.postDetailService
                )
            )
        }
    }
}
```

화면에서는 `AppRouter`로 이동합니다.

```swift
struct HomeView: View {
    @Environment(AppRouter.self) private var router

    private func postRowView(_ post: HomePostModel) -> some View {
        Button(post.title) {
            router.push(.postDetail(postID: post.id))
        }
    }
}
```
