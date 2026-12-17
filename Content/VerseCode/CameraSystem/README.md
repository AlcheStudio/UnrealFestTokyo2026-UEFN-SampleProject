# CameraSystem

ゾーンに入ったプレイヤーのカメラを、ゾーンの子 entity に置いたカメラへ切り替えるサンプルです。カメラの種類や追い方は、子 entity のコンポーネントを付け替えて決めます。何人で入っても、カメラは一人ひとり別に動きます。

> **注意**：ゾーンの entity には、OverlapAll のメッシュと **`volume_detector_component`**（ZoneSystem）も付けてください。出入りの検知は detector に任せています。

## 見どころ

- **モジュール化**：`camera_zone_component` は「どのカメラか」を知りません。子 entity に付けたカメラコンポーネント（perspective / orthographic / physical）を見本にするだけです。追い方も `camera_follow_component` の派生を付け替えて変えます。
- **部品モディファイアーを積んで追い方を作る**：追従の派生は、`/Fortnite.com/SceneGraphCameras` の部品（attach to entity・set rotation・offset・boom arm・collision push・framing）を、積む順に並べた配列を `MakeModifiers` で返すだけです。後に積んだ部品は前の部品の結果に対して働くので、並びがそのまま組み方になります。
- **カメラはプレイヤーごと**：子 entity のカメラは見本です。入った人ごとに、同じ種類・同じ設定のカメラを見本の子 entity として作り、その人の director に足します。追従のモディファイアーはカメラに積むので、1 台を全員で使うと、全員の分が同じカメラに積み重なってしまうためです。
- **シーンに入れてから積む**：作ったカメラは、シーンに入る前だとモディファイアーが効かず、`AddCamera` も失敗します。ゾーンは entity を足したあと `Sleep(0.0)` で 1 フレーム待ってから、積む → `AddCamera` の順に進めます。待っている間に出た人には足しません（`camera_zone_session` の `Closed`）。
- **出入りの検知は detector に任せる**：ゾーンの entity に ZoneSystem の `volume_detector_component` を並べ、その `volume_entered_event` / `volume_exited_event` を `OnReceive` で受け取ります（継承はしない）。追従の対象（キャラクターの entity）は、入った瞬間に detector の `FindCharacterEntity` で取ります。分からないときは `Target` を `false` にして、追従なしでカメラだけ切り替えます（1 回だけ Print）。
- **scene_event**：ゾーンは出入りを `camera_target_event`（その人専用のカメラ付き）として `SendDown` します。子のカメラ側の `camera_*_follow_component` が受け取って、その人のカメラにモディファイアーを積みます。出たらカメラの entity ごと消すので、外す処理は要りません。
- **切り替えのブレンド**：カメラの移り方は、`camera_component` の `GetEnterTransition`（入ってくる側）と `GetExitTransition`（出ていく側。こちらが優先）で決まります。ゾーンが作るカメラはこの 2 つを上書きして、ゾーンの `BlendKind` と `BlendSeconds` から作った `camera_transition` を返します。
- **director の 3 つの層**：プレイヤーの `camera_director_component` には `PreCameraModifiers` / `PostCameraModifiers` / `PresentationCameraModifiers` の 3 つのスタックがあります。
  - Pre：どのカメラが選ばれるより前に走る層（カメラ全体で共通の初期値を入れる）
  - Post：カメラが決まり、ブレンドまで終わった結果に走る層（当たり判定や反動など、ブレンド中に何度も走らせたくないもの）
  - Presentation：見た目だけの仕上げの層（揺れなど。照準や移動方向には影響しない）

  `camera_layer_bob_component` の派生が、それぞれの層に上下に揺れるモディファイアーを積みます。カメラ側の `CameraModifiers`（Main 層）に積む `camera_follow_component` との置き場所の違いが見どころです。
- **camera_modifier の自作**：`camera_bob_modifier` の `Evaluate` は `<reads>` なので時間を取れません。component が `OnSimulate` で毎フレーム `Offset` を入れ、`Evaluate` は `CloneCameraState` で元の状態をコピーして `RenderLocation` だけ差し替えます。
- **部品の設定もクラスで渡す**：回り込みカメラの腕の補間（`BoomLengthInterpolationSettings`）や自動回り込み（`AutoRotateSettings`）は、`fort_critical_damper_camera_value_interpolation_settings` などの設定クラスを作って渡します。
- **cancelable で後始末**：`AddCamera` と、director の層に積んだ `AddModifier` の戻り値の `cancelable` をプレイヤーごとに覚えておき、出たら `Cancel` で外します。作ったカメラの entity は、元のカメラへ戻るブレンドが終わってから（`BlendSeconds` + 2 秒後に）消します。
- **Verse の書き方**
  - 種類の選択（`camera_blend_kind`、`camera_framing_motion`）は enum にして、`case` で分けます。
  - 失敗しうる式の結果を option で受けるときは `option{...}` で包みます（`option{Entity.GetComponent[volume_detector_component].FindCharacterEntity[Player]}` の形）。
  - map から 1 件消す API がないので、UtilitySystem の `WithoutPlayer` で残す分だけの map を作り直します。

## component 一覧

| component | 役割 | 付ける場所 | 主な @editable |
|---|---|---|---|
| `camera_zone_component` | 入ったプレイヤー専用のカメラを見本のカメラから作り、その人の `camera_director_component` に `AddCamera`。出たら `Cancel` してカメラを消す。出入りを `camera_target_event` で `SendDown` | ゾーンの entity（同じ entity に OverlapAll のメッシュと `volume_detector_component`、子 entity に見本のカメラ） | `Priority`, `BlendKind`, `BlendSeconds` |
| `camera_follow_component`（抽象・直接は付けない） | 入った人のカメラにモディファイアーを積む基底。派生が `MakeModifiers` で「何をどの順に積むか」を決める | — | — |
| └ `camera_fixed_angle_follow_component` | 決まった角度と距離から見下ろして追う（attach → set rotation → offset） | 見本のカメラを付けた子 entity | `CameraDistance`, `Pitch`, `Yaw` |
| └ `camera_orbit_follow_component` | プレイヤーのまわりを、視点の操作で回り込めるカメラ（attach → offset → boom arm → collision push） | 同上 | `CameraDistance`, `Height`, `ArmDamping`, `AutoRotate`, `AvoidWalls` |
| └ `camera_framing_follow_component` | 置いた位置から、プレイヤーを画面の中に収め続ける（panning framing / dolly framing） | 同上 | `Motion`（Pan / Dolly）, `ReframeDamping` |
| `camera_layer_bob_component`（抽象・直接は付けない） | 入ったプレイヤーの `camera_director_component` の層に `camera_bob_modifier` を積む。出たら `Cancel`。どの層かは派生で選ぶ | 同上 | `Amplitude`, `Period` |
| └ `camera_pre_bob_component` / `camera_post_bob_component` / `camera_presentation_bob_component` | Pre / Post / Presentation の層に積む | 同上 | なし |
| `camera_fov_component` | 同じ entity の `perspective_camera_component.FieldOfView`（ラジアン）に、度で指定した画角を `DegreesToRadians` で入れる | 見本の `perspective_camera_component` と同じ entity | `FovDegrees` |

イベント：`camera_target_event`（`Zone`：送り元のゾーン、`Player`：出入りした人、`Camera`：その人専用のカメラ、`Target`：キャラクターの entity（分からなければ `false`）、`Entered`：入った / 出た）

実行時に作るカメラ：`camera_zone_perspective_camera` / `camera_zone_orthographic_camera` / `camera_zone_physical_camera`（`GetEnterTransition` / `GetExitTransition` を上書きした派生。エディターには置かない）

モディファイアー：`camera_bob_modifier`（`camera_modifier` の派生。`Offset` のぶんだけ `RenderLocation` を上下にずらす）

## ファイル

| ファイル | 中身 |
|---|---|
| `CameraZone.verse` | `camera_zone_component` と、1 人ぶんの状態 `camera_zone_session` |
| `CameraZoneCamera.verse` | ブレンドの種類 `camera_blend_kind`、プレイヤーごとのカメラの派生、見本からのコピー |
| `CameraEvents.verse` | `camera_target_event` |
| `CameraDirector.verse` | プレイヤーの `camera_director_component` を探す `FindCameraDirector` |
| `CameraFollow.verse` / `FollowKit/` | 追従の基底と、その派生 |
| `CameraLayers.verse` | `camera_bob_modifier` と、director の層に積む component |
| `CameraFov.verse` | `camera_fov_component` |
| `CameraTooltips.verse` | `@editable` の説明とカテゴリ |

## イベントの流れ

```
プレイヤーがゾーンに入る
  → volume_detector_component：SendUp(volume_entered_event)
  → camera_zone_component（OnReceive、Volume = Entity）：見本のカメラをコピーして、見本の子 entity としてシーンに足す
  → Sleep(0.0)（シーンに入るのを待つ）
  → SendDown(camera_target_event{Entered := true})
      → camera_*_follow_component：その人のカメラの CameraModifiers に、MakeModifiers が返した順に AddModifier
      → camera_*_bob_component：その人の director の、派生が決めた層に AddModifier
  → Director.AddCamera(その人のカメラ, Priority)（GetEnterTransition のブレンドで移る）
プレイヤーが出る
  → AddCamera の cancelable を Cancel（GetExitTransition のブレンドで戻る）
  → SendDown(camera_target_event{Entered := false})
      → camera_*_bob_component：その人の分のモディファイアーを Cancel
  → BlendSeconds + 2 秒後に、その人のカメラの entity を消す（積んだモディファイアーも一緒に消える）
```

`camera_fov_component` はイベントに関係なく、`OnBeginSimulation` で見本のカメラに画角を入れるだけです。入った人のカメラは、その画角をコピーして作られます。

## レベルでの置き場所

エリア中心 (8000, 8000)。どのゾーンも子に見本のカメラの entity を 1 つ持っています。

- `CameraFixedZone`：固定位置のカメラ
- `CameraTopDownZone`：見下ろしで追うカメラ
- `CameraOrthoZone`：平行投影（orthographic）のカメラ
- `CameraOrbitZone`：回り込めるカメラ

## 試してみよう

1. `CameraTopDownZone` の子のカメラから `camera_fixed_angle_follow_component` を外し、`camera_orbit_follow_component` を付ける。同じゾーンが回り込みカメラになります。
2. `camera_fixed_angle_follow_component` の `Pitch` を -80 にする。ほぼ真上からの見下ろしになります。`Yaw` を 90 にすると、見下ろす方角が変わります。
3. `CameraFixedZone` の子のカメラの entity を動かす / 回す。ゾーンに入ったときの画面がそのまま変わります（追従コンポーネントがなければ固定カメラ）。
4. 2 人で同じゾーンに入る。それぞれのカメラが自分のキャラクターを追います。
5. `CameraFixedZone` の子のカメラに `camera_framing_follow_component` を付ける。カメラは動かずに向きだけ変えて、プレイヤーを画面に収め続けます。`Motion` を `Dolly` にすると、向きは変えずに横へ動いて追います。
6. ゾーンの `BlendKind` を `Cut`、`Smoother` に変え、`BlendSeconds` を 2 にして出入りする。カメラの移り方が変わります。
7. `camera_orbit_follow_component` の `AutoRotate` をオンにする。視点を動かさずに走ると、カメラが後ろへ回り込みます。
8. 子のカメラコンポーネントを perspective から orthographic に付け替える。Verse はそのままで投影方法が変わります。
9. 子のカメラの entity に `camera_presentation_bob_component` を付け、`camera_post_bob_component` / `camera_pre_bob_component` に付け替えて見比べる。Presentation は見た目だけが揺れ、Post はブレンド後の結果が揺れ、Pre はカメラが評価される前の状態が揺れます（Pre の揺れは追従モディファイアーなどに上書きされて見えないことがあります）。`Amplitude` を 50、`Period` を 0.3 にすると違いが分かりやすくなります。
10. perspective のカメラの entity に `camera_fov_component` を付け、`FovDegrees` を 60 と 120 で比べる。`FieldOfView` はラジアンなので、度で書きたいときはこのコンポーネントを通します。

## UE5 との違い

- UE5 の `SetViewTargetWithBlend` で PlayerController のビューを切り替える代わりに、プレイヤーの `camera_director_component` にカメラを優先度つきで足し、`cancelable` で外します。ブレンドは引数ではなく、カメラ側の `GetEnterTransition` / `GetExitTransition` で返します。
- SpringArm などのコンポーネント構成ではなく、「カメラモディファイアー」を積み重ねて追従の仕方を変えます。SpringArm に近いのが boom arm、壁よけに近いのが collision push です。
- UE5 の CameraModifier（PlayerCameraManager に足す）に近いのが director の 3 層です。どの層に積むかで「ゲームプレイに影響する揺れ」と「見た目だけの揺れ」を分けられます。

## 注意

- `perspective_camera_component.FieldOfView` はラジアンです。度で考えたいときは `camera_fov_component` のように `DegreesToRadians` で直します。
- `AddModifier` はスタックの末尾に足します。積む順番がそのまま意味になります。
- boom arm の向きは、カメラの entity ではなくプレイヤーの視点から来ます。決まった向きで写したいときは set rotation を使います（`camera_fixed_angle_follow_component`）。
- 見本のカメラからコピーするのは、種類（perspective / orthographic / physical）とその設定（`FieldOfView` / `OrthographicProjectionWidth` / `Body`・`Lens`、`NearClippingPlaneDistance`）だけです。エディターで見本の `CameraModifiers` に積んだモディファイアーは引き継がれないので、追い方は `camera_*_follow_component` で決めます。
- 子 entity にこの 3 種類のカメラが無いときは、切り替えずに 1 回だけ Print します。
- Scene Graph のカメラで見せている間も、キャラクターが向く方向とインタラクトできる距離は、Fortnite のカメラを基準にします。見下ろしなどで操作がずれるときは、Third Person Controls デバイスなどで Fortnite 側のカメラを近い形にしておきます。
