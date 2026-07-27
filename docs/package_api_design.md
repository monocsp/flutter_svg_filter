# flutter_svg_filter — 공개 패키지 API 설계안

> 조사일 2026-07-27. pub.dev 인기(likes 순) 이펙트/애니메이션 패키지들의 API 형태를 조사해,
> "다른 프로젝트에서 SVG(및 임의 위젯)에 이펙트를 얹을 때 가장 쓰기 쉬운 형태"를 정한 문서.
> 근거 자산: `lib/`의 검증된 유틸 + `example/`의 이펙트 구현(필터 카탈로그 10종, gloss/sparkle/wobble, 셰이더 4종).

---

## 1. pub.dev 조사 요약 (2026-07-27 관측값)

| 패키지 | Likes | 주간 DL | API 패턴 |
|---|---|---|---|
| animations (공식) | 6.86k | 1.07M | 프리셋 트랜지션 위젯 |
| flutter_svg | 5.91k | 4.44M | 위젯 파라미터로 `colorFilter:` 주입 (`<filter>` 미지원 — 우리가 메꿀 공백) |
| animated_text_kit | 5.67k | 124k | 효과 객체 리스트 (텍스트 전용) |
| shimmer | 5.44k | 1.38M | 래퍼 위젯 + named constructor (`Shimmer.fromColors`) |
| animate_do | 4.91k | 85k | 효과별 래퍼 위젯 + v5부터 extension 병행 |
| lottie | 4.57k | 1.78M | 에셋 플레이어 |
| **flutter_animate** | **4.23k** | 909k | **`effects: [효과객체]` 코어 + `.animate().fade().scale()` 체이닝 설탕** |
| skeletonizer | 2.33k | 472k | 래퍼 + effect 객체 주입 + `enabled:` bool |
| flutter_staggered_animations | 2.19k | 121k | 중첩 래퍼 + InheritedWidget 설정 상속 |
| simple_animations | 2.0k | 63k | 빌더/컨트롤러 + MovieTween 타임라인 |
| blur | 374 | 44k | 래퍼 + `.blurred()` extension 병행 |
| flutter_shaders | 128 | **981k** | AnimatedSampler — "직접 쓰는 API"가 아니라 타 패키지의 구현 기반 |

**관찰된 지배 패턴:**

1. **래퍼 위젯** — 거의 모든 상위 패키지가 최소한 이 형태를 제공 (Flutter 개발자의 기본 멘탈 모델).
2. **효과 객체 리스트 + extension 체이닝 설탕** — flutter_animate가 정립. `Animate(effects:[...])`가 진실의 원천, 체이닝은 그 위의 문법 설탕. animate_do·blur도 이중 제공을 따라가는 중.
3. **named constructor 프리셋** — `Shimmer.fromColors`, `Motion.elevated` 처럼 "한 줄 프리셋"이 채택률을 만든다.

**피해야 할 패턴 (likes 하위권의 공통점):**
- 대체 위젯 키트 (flutter_glow의 `GlowText` 등 — 임의 child에 못 씀, 162 likes)
- 올인원 파라미터 컨테이너 (glassmorphism — 합성 불가, 530 likes)
- 컨트롤러-우선 API (simple_animations — 표현력은 높지만 러닝커브)

**SVG `<filter>`는 원래 "필터 프리미티브의 체인"** (feGaussianBlur → feColorMatrix → …)이므로
효과-객체-리스트 모델과 개념이 1:1 대응된다. → flutter_animate 모델 채택이 자연스럽다.

---

## 2. 채택하는 API 형태

### 코어: 래퍼 위젯 + 효과 객체 리스트

```dart
SvgFx(
  enabled: true,                 // skeletonizer식 전체 on/off
  effects: [
    BlurFx(sigma: 4),                          // feGaussianBlur
    ColorMatrixFx.saturation(1.4),             // feColorMatrix
    GlossFx(intensity: 0.6, sparkle: 0.95),    // feSpecularLighting (셰이더)
    WobbleFx(),                                // 애니메이션 효과도 같은 리스트에
  ],
  child: SvgPicture.asset('assets/stone.svg'),
)
```

- `child`는 **임의 위젯** — SVG 전용이 아니다 (SvgPicture, Image, 어떤 서브트리든).
- 리스트 순서 = 적용 순서 (SVG 필터 체인과 동일한 의미론, `FilterMatrixBuilder`가 이미 순서 고정의 선례).

### 설탕: extension 체이닝

```dart
SvgPicture.asset('stone.svg').fx().blur(4).saturate(1.4).gloss().wobble();
```

flutter_animate처럼 체이닝은 내부적으로 `SvgFx(effects: [...])`를 만드는 설탕일 뿐,
두 문법은 완전 등가. 문서·테스트는 코어 기준으로 작성.

### 프리셋: named constructor (마케팅 표면)

```dart
SvgFx.glossy(child: ...)                        // gloss + sparkle 묶음
SvgFx.gooey(blur: 12, threshold: -7, child: ...) // metaball 스택
SvgFx.photo(PhotoFilterPreset.warmFilm, child: ...)
```

### 타이밍 인체공학 (flutter_animate에서 채택)

- 애니메이션 효과는 `delay / duration / curve`를 받고, 미지정 시 **앞 효과 값을 상속**.
- `500.ms`, `1.2.s` Duration extension 제공.
- 기본 autoPlay; 탈출구로 `controller:` 주입 (외부 AnimationController 동기화).

---

## 3. 효과 클래스 ↔ SVG 프리미티브 매핑

구현 기술은 이미 example에서 전부 검증됨 (filter_catalog_page의 10종 비교).

| 효과 클래스 | SVG 대응 | 구현 | 상태 |
|---|---|---|---|
| `BlurFx(sigma)` | feGaussianBlur | `ImageFiltered` + `ImageFilter.blur` | 내장 ✅ |
| `ColorMatrixFx(matrix)` + `.brightness/.saturation/.sepia/...` | feColorMatrix | `ColorFiltered` + 기존 `ColorMatrixUtils`/`FilterMatrixBuilder` | 내장 ✅ (sRGB 주의: SVG 기본은 linearRGB) |
| `MorphologyFx.dilate/erode(radius)` | feMorphology | `ImageFilter.dilate/erode` | 내장 ✅ |
| `GooeyFx(blur, gain, threshold)` | blur+alpha ramp | ColorFiltered(밖)→ImageFiltered(안) 스택, threshold ×255 | 검증 ✅ |
| `DropShadowFx(dx, dy, sigma, color)` | feDropShadow | 실루엣 사본 스택 (`_DropShadowNative` 승격) | 검증 ✅ |
| `GlowFx(sigma, color)` | blur+feMerge | 블러 사본 2단 + 원본 스택 (`_GlowNative` 승격) | 검증 ✅ |
| `GlossFx(intensity, sparkle)` | feSpecularLighting | `gloss.frag` + GlossPainter | 검증 ✅ 셰이더 |
| `GrainFx(intensity)` | feTurbulence | `grain.frag` | 검증 ✅ 셰이더 |
| `DisplaceFx(scale, noiseScale, touch)` | feDisplacementMap | `displacement.frag` | 검증 ✅ 셰이더 |
| `EmbossFx(amount)` | feConvolveMatrix | `convolve.frag` | 검증 ✅ 셰이더 |
| `ShimmerFx` / `SparkleFx(specs)` | — | SparklePainter (Canvas, 완전 제네릭) | 검증 ✅ |
| `WobbleFx` / `.kick(fx, fy)` | — | WobbleKick (순수·단위테스트 완료) + Transform | 검증 ✅ |

셰이더 계열은 `ShaderRuntime`(FragmentProgram 캐시 + Impeller 판정 + fail-soft)을 공통 기반으로 쓰고,
실패 시 crash 없이 원본 렌더(또는 blur 폴백)로 강등한다 — example에서 확립한 규약.

---

## 4. 패키지 레이어링

```
lib/
  flutter_svg_filter.dart        // 단일 진입 export
  src/
    core/                        // 이미 있음 (승격 완료)
      color_matrix_utils.dart, filter_matrix_builder.dart,
      photo_filter_preset.dart, svg_rasterizer.dart
    effects/                     // Fx 효과 객체들 (선언적 데이터 클래스)
      fx.dart                    // sealed base: StaticFx / ShaderFx / MotionFx
      blur_fx.dart, color_matrix_fx.dart, gooey_fx.dart, ...
    runtime/                     // 효과 해석기
      svg_fx.dart                // SvgFx 위젯: 리스트를 위젯 트리로 접기
      shader_runtime.dart        // ShaderRuntime 승격
      fx_extensions.dart         // .fx() 체이닝 설탕
    painters/
      gloss_painter.dart, sparkle_painter.dart, shader_texture_painter.dart
    motion/
      wobble_kick.dart           // 순수 로직 (테스트 포함 승격)
shaders/                         // gloss/grain/displacement/convolve.frag
                                 // → 'packages/flutter_svg_filter/shaders/…' 키로 로드
```

- **정적 필터**(Blur/ColorMatrix/Morphology/Gooey/Shadow/Glow)는 위젯 합성만으로 접힘 — ticker 불필요.
- **셰이더 효과**는 리스트에 하나라도 있으면 SvgFx가 내부에서 child를 텍스처로 캡처(SvgRasterizer 또는 flutter_shaders의 AnimatedSampler)해 셰이더에 공급.
- **모션 효과**는 SvgFx가 단일 long-period(120s) ticker를 호스트 — 효과 개수와 무관하게 컨트롤러 1개.
- 성능 규약(example에서 확립): RepaintBoundary 기본 삽입, `shouldRepaint`에서 time 제외(repaint listenable 담당), `Listenable.merge`, 소스 위젯 캐싱.

---

## 5. 승격 로드맵

**Phase 1 — 순수 로직 (의존성 0, 테스트 이식 포함)**
`WobbleKick`, `SparklePainter`+`SparkleSpec`, `ShaderRuntime`+`ShaderLoadResult`

**Phase 2 — Fx 코어**
`Fx` sealed 계층 + `SvgFx` 위젯 + 정적 필터 6종 (Blur/ColorMatrix/Morphology/Gooey/DropShadow/Glow)

**Phase 3 — 셰이더 효과**
`shaders/` 4종 이동 + pubspec 등록, `GlossFx/GrainFx/DisplaceFx/EmbossFx`, fail-soft 폴백

**Phase 4 — 설탕·프리셋·문서**
`.fx()` extension 체이닝, `SvgFx.glossy/.gooey/.photo` 프리셋, `Duration` extension,
README에 셰이더 비용·플랫폼 폴백 명시 (skeletonizer/motion 관행)

**Phase 5 — 모션 통합**
`WobbleFx`(+tap kick), `SparkleFx`, delay/duration/curve 상속, `controller:` 탈출구

---

## 6. 미해결 결정 사항

- **패키지/위젯 이름**: 효과가 SVG 전용이 아니므로 `SvgFx` 대신 `Fx`/`WidgetFx`로 갈지.
  현재 리포 이름(flutter_svg_filter)과의 정합 vs 범용성 어필의 트레이드오프.
- **flutter_shaders 의존 여부**: child→텍스처 캡처를 자체 SvgRasterizer로 한정할지(SVG 에셋만 지원),
  AnimatedSampler를 도입해 임의 위젯 캡처를 지원할지 (981k DL — 신뢰성 검증된 기반).
- **진짜 `<filter>` 파싱**: SVG 문자열의 `<filter>`를 파싱해 Fx 리스트로 자동 변환하는 상위 기능은
  v2 범위로 보류 (re_svg/full_svg_flutter 비교 결과가 근거 자료).
