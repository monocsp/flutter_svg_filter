# SVG Filter Lab

Flutter 앱에서 **SVG 기반 그래픽에 실시간 필터·인터랙션을 안정적으로 적용할 수 있는 현실적인
구조**를 검증하기 위한 PoC입니다. 프로덕션 기능이 아니라 기술 가능성 검증용 실험 화면입니다.

- Flutter **3.41.9** stable / Dart **3.11.5** (fvm)
- `flutter_svg` **2.3.0** (vector_graphics 1.2.2 / compiler 1.2.6)
- Impeller 기본 활성(iOS/Android), Fragment Shader 지원

---

## 1. 테스트 목적

1. `flutter_svg`가 일반 SVG(path/shape/gradient/clipPath/mask 등)를 정상 렌더링하는지
2. SVG 내부 `<filter>`·`feGaussianBlur`·`feColorMatrix`·`feTurbulence`·`feDisplacementMap`가
   실제로 어느 정도 지원되는지
3. 미지원 시 Flutter 네이티브(`ImageFilter`/`ColorFilter`/`BackdropFilter`/`BlendMode`)로 대체 가능한지
4. 슬라이더·드래그로 실시간 조절이 가능한지
5. Gaussian Blur + 알파 대비로 Gooey/Metaball을 구현할 수 있는지
6. 사진/SVG에 색보정(인스타 필터)을 적용할 수 있는지
7. `BackdropFilter`로 Glassmorphism을 만들 수 있는지
8. Fragment Shader로 노이즈·왜곡·liquid glass류 효과를 구현할 수 있는지
9. Android/iOS에서 성능·렌더링이 안정적인지

---

## 2. 프로젝트 구조 결정과 추가한 파일

이 워크트리(`flutter_svg_filter/kelpie`)는 **앱이 아니라 빈 Flutter 패키지 스캐폴드**였습니다
(플랫폼 폴더·main.dart·상태관리·라우팅·테마 없음). 따라서:

- **재사용 가능한 순수 로직**(색행렬 수학·프리셋·SVG 래스터라이저)은 **패키지 `lib/`** 에 두고
  단위 테스트로 검증했습니다.
- **실행 가능한 테스트 화면**(페이지·위젯·Cubit·에셋·셰이더)은 표준 패키지 관례대로 새로 만든
  **`example/` 호스트 앱**에 두었습니다. 기존 "프레임워크를 억지로 도입하지 말라"는 지침에 따라
  freezed/build_runner는 도입하지 않았고, go_router 대신 기본 `MaterialApp` 라우트를 씁니다.

### 패키지 `lib/` (재사용 · 단위 테스트 대상)

```
lib/flutter_svg_filter.dart              배럴 export
lib/src/color_matrix_utils.dart          4x5 색행렬 수학(브라이트/컨트라스트/채도/세피아/구이 알파/합성)
lib/src/filter_matrix_builder.dart       조정값 파이프라인 → 단일 행렬(곱셈 순서 고정)
lib/src/photo_filter_preset.dart         Original/Warm Film/Cool Fade/High Contrast/B&W 프리셋
lib/src/svg_rasterizer.dart              SVG → ui.Image (캐시·중복 방지·해상도 상한·dispose 안전)
test/color_matrix_utils_test.dart        색행렬 단위 테스트
test/filter_matrix_builder_test.dart     빌더/프리셋 단위 테스트
```

### 예제 앱 `example/`

```
example/lib/main.dart / app.dart / home_page.dart      진입점 + 디버그 게이트 라우트(/debug/svg-filter-lab)
example/lib/features/svg_filter_lab/
  lab_assets.dart                                        에셋·셰이더 경로 + 인라인 SVG 샘플/필터 소스
  state/svg_filter_lab_state.dart                        Equatable 불변 상태 + copyWith (freezed 아님)
  state/svg_filter_lab_cubit.dart                        설정/토글 Cubit + clampSlider
  presentation/pages/svg_filter_lab_page.dart            8개 탭 페이지
  presentation/widgets/
    filter_control_slider.dart, filter_section_card.dart, status_chip.dart   공통 위젯
    svg_render_test_section.dart          §1 SVG 기본 렌더링(실제 파서 상태 표시)
    svg_filter_support_test.dart          §2 SVG filter 태그 지원 테스트
    native_blur_demo.dart                 §3 ImageFilter.blur
    gooey_effect_demo.dart + gooey_blob_painter.dart    §4 Gooey/Metaball(드래그)
    color_filter_demo.dart                §5 색보정/프리셋
    glass_effect_demo.dart                §6 Glassmorphism(BackdropFilter vs ImageFiltered)
    shader_runtime.dart                   FragmentProgram 로더 + 지원 판정(fallback)
    shader_texture_painter.dart + shader_displacement_demo.dart   §7 Fragment Shader
    performance_info_panel.dart           §8 성능 정보(FrameTiming)
example/assets/svg_filter_lab/*.svg, test_photo.jpg      테스트 에셋
example/shaders/svg_filter_lab/grain.frag, displacement.frag   셰이더
example/test/svg_filter_lab_cubit_test.dart, svg_filter_lab_page_test.dart   단위·위젯 테스트
```

### 추가한 패키지와 이유

| 패키지 | 위치 | 이유 |
|---|---|---|
| `flutter_svg` ^2.0.10 (→2.3.0) | package + example | SVG 렌더링 및 `vg` 래스터라이즈 API |
| `flutter_bloc` ^9 | example | 설정/토글 상태 + `BlocSelector` 세밀 리빌드 |
| `equatable` ^2 | example | 코드젠 없는 불변 상태(=freezed 회피) |
| `bloc_test` ^10 | example(dev) | Cubit 테스트 |

---

## 3. 실행 방법

```bash
# 패키지 루트에서
flutter pub get

# 예제 앱 실행 (부팅된 시뮬레이터/기기 UDID 지정)
cd example
flutter run                       # 또는 -d <UDID>
flutter run --profile             # 성능 측정 시
```

검증 커맨드:

```bash
flutter analyze                   # 패키지+예제 동시 분석
flutter test                      # 패키지 단위 테스트
cd example && flutter test        # 예제 단위·위젯 테스트
cd example && flutter build ios --simulator --debug
cd example && flutter build apk --debug
```

> freezed/build_runner를 쓰지 않으므로 `dart run build_runner build`는 필요 없습니다.

---

## 4. 테스트 화면 진입 방법

예제 앱은 dev/QA 도구이므로 진입점을 **debug/profile 빌드에서만** 노출합니다
(`kReleaseMode`면 버튼 숨김). 홈의 **Open SVG Filter Lab** 버튼 →
`Navigator.pushNamed('/debug/svg-filter-lab')` → 8개 탭 화면.

탭: 기본 SVG · Filter 태그 · Native Blur · Gooey · Color · Glass · Shader · 성능.

---

## 5. flutter_svg에서 정상 지원된 SVG 기능

`vector_graphics_compiler`의 요소 디스패치 맵(`parser.dart`)에서 처리되는 요소를 기준으로 확인:

| 기능 | 지원 | 비고 |
|---|---|---|
| `<circle> <rect> <ellipse> <line> <polygon> <polyline> <path>` | ✅ | 정상 |
| `fill`, `stroke` (+ width/linecap 등) | ✅ | 정상 |
| `<g>` 그룹 + `transform` | ✅ | 정상 |
| `linearGradient` / `radialGradient` + `stop` | ✅ | 정상 |
| `clipPath` | ✅ | 정상 |
| `mask` | ⚠️ 부분 | 파서가 `mask`를 **symbol처럼** 취급(`'mask': _Elements.symbol`). 브라우저의 루미넌스 마스크와 결과가 다를 수 있어 육안 확인 필요 |

§1 화면은 상태를 **하드코딩하지 않고**, 각 인라인 SVG를 실제 파서(`vg.loadPicture`)에 넣어
성공/실패를 계산해 칩으로 표시하고, 렌더 결과와 기대 설명을 나란히 보여 줍니다.

---

## 6. flutter_svg에서 지원되지 않은 SVG Filter 기능

**결론: `flutter_svg`(vector_graphics_compiler 1.2.6)는 SVG `<filter>` 계열을 전혀 적용하지 않습니다.**

근거(소스 확인): `parser.dart`의 `_svgElementParsers` 디스패치 맵에 `filter`, `feGaussianBlur`,
`feColorMatrix`, `feTurbulence`, `feDisplacementMap`가 **존재하지 않습니다.** 미등록 요소를 만나면
`_discardSubtree()`로 하위 트리를 버리고, `assert()`로 감싼 `unhandledElement()`가 디버그 빌드에서
`unhandled element <filter/>` 경고를 **한 번** 출력합니다. 즉:

| 태그 | 결과 |
|---|---|
| `feGaussianBlur` | **무시됨** — 도형은 선명하게 그려짐 |
| `feColorMatrix` | **무시됨** — 색 변환 없음 |
| Gooey(blur+colorMatrix) | **무시됨** — 원들이 융합되지 않음 |
| `feTurbulence` | **무시됨** — 노이즈 없음(빈/단색) |
| `feDisplacementMap` | **무시됨** — 줄무늬가 왜곡되지 않음 |

- **앱은 크래시하지 않습니다.** SVG 파싱은 성공하고 도형만 필터 없이 렌더링됩니다.
- 콘솔에는 디버그 빌드에서 1회 경고만 남습니다(릴리스에서는 assert 제거되어 무경고).
- §2 화면은 각 필터 SVG를 실제로 파싱해 `SVG는 렌더링됨 · filter 무시됨` 상태를 표시하고,
  원본 렌더 결과와 "브라우저 기대 결과"를 나란히 비교합니다.

---

## 7. Native Flutter로 대체한 기능

| SVG filter | 대체 구현 | 위치 |
|---|---|---|
| `feGaussianBlur` | `ImageFiltered` + `ui.ImageFilter.blur(sigmaX,sigmaY,tileMode)` | §3 Native Blur |
| `feColorMatrix` | `ColorFiltered` + `ui.ColorFilter.matrix(20)` (`FilterMatrixBuilder`) | §5 Color |
| Gooey(blur+colorMatrix) | `ColorFiltered(알파대비)` → `ImageFiltered(blur)` → Blob `CustomPaint` | §4 Gooey |
| Glass 배경 blur/saturation | `BackdropFilter` + `ImageFilter.compose(ColorFilter.matrix, blur)` | §6 Glass |

핵심 단위(소스에서 검증):

- `ColorFilter.matrix`는 4×5 row-major, **곱셈부는 0..1, 오프셋 열(4·9·14·19)은 0..255**.
  SVG 구이 알파행 `0 0 0 18 -7` → Flutter `[…,18,-1785]`(−7×255). 파이프라인이 적용 후 **clamp** 하여
  블러의 부드러운 경계가 선명한 구이 경계로 변합니다. **ColorFiltered가 바깥, ImageFiltered(blur)가 안쪽**
  순서가 중요합니다.
- `ImageFilter.blur`의 `tileMode`는 3.41에서 **nullable(기본값 없음)** 이라 명시적으로 전달합니다.
- `ColorFilter implements ImageFilter` 이므로 `ImageFilter.compose`로 blur+채도를 배경에 함께 적용합니다.

---

## 8. Shader로 대체한 기능

`feTurbulence`/`feDisplacementMap`/grain/liquid refraction처럼 픽셀 좌표를 직접 조작하는 효과는
Fragment Shader로 구현했습니다.

- `shaders/svg_filter_lab/displacement.frag` — 절차적 value-noise 난류 + 터치 리플 왜곡
- `shaders/svg_filter_lab/grain.frag` — 시간 기반 필름 그레인

구현 방식은 **`CustomPainter` + `Paint..shader = FragmentShader`** 입니다.
샘플러 텍스처는 `SvgRasterizer`로 SVG를 `ui.Image`(512×512)로 래스터화해 넘깁니다(§12 연결).

유니폼 인덱싱(3.41 소스 확인): float/vecN은 GLSL 선언 순서대로 `setFloat(i)`(샘플러 무시, vec2는 2칸),
샘플러는 `setImageSampler`로 **0부터 별도** 인덱싱. 셰이더의 **첫 유니폼은 `vec2 uSize`** 입니다.

### `Paint.shader` vs `ImageFilter.shader`

| | `CustomPainter` + `Paint.shader` (본 구현) | `ImageFilter.shader` |
|---|---|---|
| 동작 백엔드 | **Skia + Impeller 모두** | **Impeller 전용** (`isShaderFilterSupported`) |
| 입력 | 내가 `setImageSampler`로 명시 주입 | 엔진이 자식/백드롭을 샘플러로 자동 주입 |
| 제약 | 자유 | 첫 유니폼 vec2 + 샘플러 ≥1, 아니면 `UnsupportedError` |
| 그리는 대상 | 새 픽셀을 직접 그림 | 자식/백드롭을 필터링 |

그래서 폭넓게 동작하는 `Paint.shader`를 기본 경로로 택했고, `ImageFilter.shader` 지원 여부는
§7·§8 화면에 별도 칩으로 표시만 합니다.

### Fallback

`ShaderRuntime.load()`는 에셋 없음/컴파일 실패/미지원을 모두 잡아 `error` 문자열로 반환(크래시 없음).
셰이더를 못 쓰면 §7은 래스터 이미지에 `ImageFilter.blur`를 적용한 대체 화면과 상태 메시지를 보여 줍니다.

---

## 9. Android 결과

- `flutter build apk --debug` **성공**(exit 0). 두 `.frag` 셰이더가 impellerc로 정상 컴파일됨.
- 이번 세션에서는 에뮬레이터/실기 실행 검증까지는 하지 않음(§14). Android도 Impeller 기본이므로
  iOS와 동일하게 동작할 것으로 예상(셰이더는 Skia에서도 `Paint.shader` 경로로 동작하도록 설계).

## 10. iOS 결과 (실기 검증: iPhone 17 시뮬레이터, Impeller)

- `flutter build ios --simulator --debug` **성공**(exit 0), 셰이더 컴파일 정상.
- 시뮬레이터 설치·실행 후 육안 검증 완료:
  - **§1 기본 SVG**: circle/rect/path/그라데이션/clipPath 정상 렌더, 상태 칩 "정상 렌더링"(파서 실측).
  - **§2 Filter 태그**: `feGaussianBlur` 등 모든 필터 SVG가 **도형만 선명하게** 렌더(블러/색변환 없음),
    칩 "SVG는 렌더링됨 · filter 무시됨". 크래시 없음. → 핵심 결론 실측 확인.
  - **§4 Gooey**: 세 Blob이 하나의 유기적 metaball로 융합(알파대비 파이프라인 정상).
  - **§5 Color**: `test_photo.jpg` 정상 로드, 프리셋/슬라이더 동작.
  - **§6 Glass**: `BackdropFilter`가 카드 뒤 블롭만 블러(밖은 선명), 프로스트 카드 정상.
  - **§7 Shader**: "Shader 지원됨" + "ImageFilter.shader(Impeller) 지원", displacement 셰이더가
    SVG 래스터 텍스처를 실제로 왜곡(직선 → 물결). SVG→ui.Image 래스터라이즈 정상.

## 11. Web에서 예상되는 차이

- `flutter_svg` 자체 동작은 동일(필터 무시). 셰이더는 **CanvasKit** 백엔드에서 `FragmentProgram`이
  동작하지만 `ImageFilter.shader`는 웹에서 지원되지 않습니다(`isShaderFilterSupported=false`).
- `BackdropFilter`는 웹에서 성능/정확도가 네이티브보다 떨어질 수 있습니다.
- `Picture.toImage` 래스터라이즈는 CanvasKit에서 동작하나 비용이 큽니다.
- (이번 PoC는 웹을 직접 실행 검증하지 않았습니다 — §14 참고.)

## 12. 성능상 주의점

- 슬라이더 이동 시 **SVG 재파싱 금지**: SVG 위젯은 필드로 1회 생성해 재사용, 필터 값만 갱신.
- 애니메이션은 **Cubit에서 60fps emit 금지**: `AnimationController`/`Ticker`로 구동, 상태는 설정값만.
- `BlocSelector`/`buildWhen`으로 필드 단위 리빌드, 프리뷰에 `RepaintBoundary`.
- `SvgRasterizer`: 동일 크기 캐시·중복 래스터 방지·`maxDimension` 상한·`dispose`로 이미지 수명 관리.
- `FrameTiming`은 `addTimingsCallback`을 **필드 참조 1개**로 등록/해제(같은 참조로만 remove).
  **디버그 빌드 수치는 과장**되므로 정확한 측정은 `flutter run --profile` + DevTools > Performance.
  Shader compilation jank(첫 프레임 스파이크)도 프로파일에서 확인.

## 13. 프로덕션 적용 추천 방식

```
flutter_svg  → SVG의 path/shape/gradient/clipPath 등을 "그리는" 용도로 사용.
Gaussian blur / color matrix / Gooey / glass → Flutter의 ImageFilter / ColorFilter /
                                               BackdropFilter / BlendMode 로 처리.
Turbulence / displacement / grain / liquid refraction → Fragment Shader 로 처리.
SVG 내부 <filter> 태그를 "그대로" 실행해야 한다면 WebView 또는 별도 SVG 런타임을 검토.
```

- 재사용 로직(색행렬·프리셋·래스터라이저)은 패키지로 분리해 단위 테스트로 고정.
- 셰이더 효과는 항상 지원 판정 + blur/ColorFilter fallback을 함께 둘 것.

## 14. 확인하지 못한 항목

- 실제 물리 Android/iOS 기기에서의 장시간 성능·발열(시뮬레이터/에뮬레이터 위주 검증).
- Web(CanvasKit) 런타임 실행 검증.
- 대형/복잡 SVG의 래스터라이즈 비용 벤치마크.
- `ImageFilter.shader` 경로(Impeller 전용)의 실제 적용 예시는 미구현(지원 판정만).

## 15. 알려진 문제

- `mask`는 flutter_svg에서 symbol로 취급되어 브라우저와 결과가 다를 수 있음(§5 부분지원).
- Gooey는 blur/gain/threshold 조합에 따라 경계가 과하게 끊기거나 뭉개질 수 있음(파라미터 튜닝 필요).
- 디버그 빌드의 성능 수치는 참고용(과장됨).
- 셰이더 애니메이션 시간(`uTime`)은 100초 주기로 순환(데모용, 장시간 관찰 시 미세 점프 가능).

---

## 최종 결론

> **`flutter_svg`는 SVG의 path·shape·gradient·clipPath 등을 그리는 용도로 사용한다.**
> **Gaussian blur·color matrix·Gooey·glass 효과는 Flutter의 `ImageFilter`·`ColorFilter`·
> `BackdropFilter`·`BlendMode`로 처리한다.**
> **Turbulence·displacement·grain·liquid refraction처럼 픽셀 좌표를 직접 조작하는 효과는
> Fragment Shader로 처리한다.**
> **SVG 내부의 `<filter>` 태그를 그대로 실행해야 한다면 WebView 또는 별도의 SVG 런타임을 검토해야 한다.**

이 PoC의 실제 테스트 결과는 위 결론과 일치합니다.

### 추가 발견 (2026-07) — 네이티브 SVG 필터 런타임

위 "별도의 SVG 런타임"에 해당하는 실제 옵션을 확인했습니다: **`full_svg_flutter`** 패키지는
**WebView·셰이더 없이** Flutter 페인터 안에서 SVG `<filter>` 17종(feGaussianBlur·feColorMatrix·
feTurbulence·feDisplacementMap·feSpecularLighting 등)과 **SMIL/CSS 애니메이션**을 직접 실행합니다.
`docs/glossy_stone.md`의 보석은 이 방식으로 **진짜 SVG 필터**로 다시 구현했습니다(시뮬레이터에서
gooey 융합·feGaussianBlur·무빙 sheen·sparkle 동작 확인). 단, 매우 신생 패키지이므로 저사양/구형
기기·다중 인스턴스 성능은 별도 검증이 필요합니다. 리터럴 SVG 필터가 꼭 필요하면
**① `full_svg_flutter`(네이티브) → ② WebView** 순으로 검토하고, 순수 실시간/인터랙션 효과는
여전히 Fragment Shader/Canvas가 더 가볍고 제어가 쉽습니다.

### 추가 발견 (2026-07) — SVG 필터 카테고리 3종 엔진 비교 (`/debug/filter-catalog`)

"앱 효과를 개별 패키지 대신 SVG `<filter>` 몇 개로 처리 가능한가"를 검증하기 위해, 필터 기능을
**카테고리**로 나누고 각 카테고리를 **① SVG filter(WebView) / ② re_svg(resvg) / ③ Flutter
네이티브** 세 방식으로 나란히 렌더하는 스크롤 비교 화면을 추가했습니다
(`--dart-define=FILTER_CATALOG=true`).

| 카테고리 | SVG 프리미티브 | re_svg | Flutter 네이티브 |
|---|---|---|---|
| 가우시안 블러 | feGaussianBlur | ✅ | ✅ `ImageFilter.blur` |
| 컬러 매트릭스 | feColorMatrix | ✅ | ✅ `ColorFilter.matrix` (동일 행렬) |
| 모폴로지 | feMorphology | ✅ | ✅ `ImageFilter.dilate/erode` |
| 구이(metaball) | feGaussianBlur+feColorMatrix | ✅ | ✅ blur+ColorFilter 조합 |
| 드롭 섀도우 | feDropShadow | ✅ | ✅ 그림자 사본 스택 |
| 글로우/블룸 | feGaussianBlur+feMerge | ✅ | ✅ 블러 사본 스택 |
| 스페큘러 조명 | feSpecularLighting | ⚠️ 정적(애니 X) | ⚙️ `gloss.frag` 셰이더 |
| 터뷸런스 | feTurbulence | ✅ | ⚙️ `grain.frag` 셰이더 |
| 디스플레이스먼트 | feDisplacementMap | ❌ 결과 부정확 | ⚙️ `displacement.frag` 셰이더 |
| 컨볼루션(엠보스) | feConvolveMatrix | ✅ | ⚙️ `convolve.frag` 셰이더 |

**결론:**
- **흔한 앱 효과 6종**(블러·컬러·모폴로지·구이·섀도우·글로우)은 **Flutter 내장
  `ImageFilter`/`ColorFilter`만으로** SVG 필터와 픽셀 수준으로 동일하게 재현됩니다 — 별도 패키지 불필요.
- **re_svg(resvg 0.42.0)** 는 대부분의 필터를 **브라우저와 동일하게 네이티브로** 렌더합니다(단, 정적).
  예외: **`feDisplacementMap` 부정확**, **base64 `<image>`+필터 → 검은 화면**.
- **feColorMatrix 색공간 주의**: SVG 기본은 linearRGB, Flutter는 sRGB. `color-interpolation-filters="sRGB"`
  를 주면 세 엔진이 일치합니다.
- **조명/노이즈/왜곡/컨볼루션**은 Flutter 내장이 없어 **Fragment Shader**로 처리해야 합니다(재현은 가능).
