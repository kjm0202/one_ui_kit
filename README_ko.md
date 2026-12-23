![One UI Kit for Flutter](screenshots/banner.png)

# One UI Kit

[English](README.md) · [pub.dev](https://pub.dev/packages/one_ui_kit) · [API 문서](https://pub.dev/documentation/one_ui_kit/latest/) · [예제](https://pub.dev/packages/one_ui_kit/example) · [변경 내역](https://pub.dev/packages/one_ui_kit/changelog)

One UI Kit은 삼성 One UI 8.5와 9에서 영감을 받은 Flutter 위젯 라이브러리입니다.

## 설치

One UI Kit 1.0.0을 사용하려면 Flutter 3.50 이상이 필요합니다.

Flutter 프로젝트 디렉터리에서 다음 명령을 실행하세요.

```sh
flutter pub add one_ui_kit
```

## 테마 설정하기

`OneUiApp`은 기본적으로 시스템의 라이트 모드와 다크 모드 설정을 따릅니다.
`theme`에는 `OneUiThemeData.light()`를, `darkTheme`에는 `OneUiThemeData.dark()`를
지정하세요. 두 테마 모두 `primaryColor`로 강조색을, `fontFamily`로 글꼴을,
`blurEnabled`로 배경 흐림 효과를 설정할 수 있습니다.

화면의 일부에만 테마를 적용하려면 해당 영역을 [OneUiTheme](https://pub.dev/documentation/one_ui_kit/latest/one_ui_kit/OneUiTheme-class.html) 위젯으로 감싸세요.
그 안의 위젯에서 `OneUiTheme.of(context)`를 호출하면 현재 적용된 색상과 텍스트 스타일을 확인할 수 있습니다.

패키지에는 글꼴 파일이 포함되어 있지 않습니다. Android 기기에 설치된 호환 글꼴을
사용하려면 `runApp`을 실행하기 전에 `WidgetsFlutterBinding.ensureInitialized()`와
`await OneUiTypography.loadDeviceFonts()`를 차례로 호출하세요.

## 라이선스 및 고지

One UI Kit은 (주)삼성전자와 제휴 관계가 없는 비공식 프로젝트입니다. Samsung, Samsung Galaxy, One UI 등은 (주)삼성전자의 상표 또는 등록상표입니다.

이 프로젝트에는 [MIT 라이선스](https://pub.dev/packages/one_ui_kit/license)가 적용됩니다. 단, 예제 앱에 포함된 삼성 앱 아이콘 등의 고유 에셋 저작권은 (주)삼성전자에 있으며 이를 상업적 이용 및 배포시 받는 불이익에 대해서는 책임지지 않습니다.
