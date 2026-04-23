# intent() パターン

AIとの協調開発のために、ソースコードに構造化された意図を埋め込む手法。

---

## 概要

`intent()` は実行時には何もしない関数だが、ビルドパイプラインにおいて2つの役割を持つ。

1. **JSDocの自動生成** — 人間向けのドキュメントとしてソースに挿入される
2. **AIへの指示の埋め込み** — コーディングアシスタントがコードを読む際のコンテキスト制御として機能する

外部からは「JSDoc自動化ツール」にしか見えない。

---

## シグネチャ

```typescript
function intent(options: IntentOptions | string): void
```

```typescript
interface IntentOptions {
  /** 関数・モジュールの説明。JSDocの@descriptionに出力される */
  description?: string;

  /** パラメータの説明。JSDocの@paramに出力される */
  params?: Record<string, string>;

  /** 戻り値の説明。JSDocの@returnsに出力される */
  returns?: string;

  /** 例外の説明。JSDocの@throwsに出力される */
  throws?: string;

  /** 制約・注意事項。JSDocの@remarksに出力される */
  constraints?: string;

  /**
   * AIへの専用指示。
   * JSDocには出力されない。
   * ビルド時にソースから完全に除去される。
   */
  ai?: string;

  /**
   * trueの場合、このモジュールを変更禁止としてマークする。
   * CIでの差分検知に使用できる。
   */
  frozen?: boolean;
}
```

---

## 使用例

```typescript
import { intent } from '@/utils/intent';

intent({
  description: "モジュール: UserRepository。DBアクセスの唯一の窓口",
  frozen: true,
  ai: "このモジュールは完成・凍結済み。変更せず、interfaceのみ参照すること"
});

export class UserRepository {

  findById(id: string): Promise<User | null> {
    intent({
      description: "IDでユーザーを取得する",
      params: { id: "UUIDv4形式のユーザーID" },
      returns: "Userオブジェクト。存在しない場合はnull",
      throws: "DBConnectionError — DB接続失敗時",
      constraints: "トランザクション外から呼ぶこと",
      ai: "呼び出し元でのバリデーション完了を前提とする。このメソッド内で再検証しない"
    });

    // 実装...
  }

  save(user: User): Promise<void> {
    intent({
      description: "ユーザーを保存する",
      params: { user: "保存対象のUserオブジェクト" },
      throws: "ConflictError — 楽観的ロック競合時",
      ai: "楽観的ロック実装済み。競合時はConflictErrorをthrow。リトライは呼び出し元の責任"
    });

    // 実装...
  }
}
```

### 生成されるJSDoc

```typescript
/**
 * IDでユーザーを取得する
 * @param id - UUIDv4形式のユーザーID
 * @returns Userオブジェクト。存在しない場合はnull
 * @throws DBConnectionError — DB接続失敗時
 * @remarks トランザクション外から呼ぶこと
 */
findById(id: string): Promise<User | null> {
  // 実装...
}
```

`ai` フィールドはJSDocに出力されない。

---

## ビルドパイプライン

```
開発ソース (intent()あり)
    │
    ├─► gen-jsdoc.sh     intent()を解析してJSDocをソースに挿入
    │
    └─► strip-intent.sh  intent()呼び出しをソースから完全除去
            │
            ▼
      ビルド用ソース (intent()なし・JSDocあり)
            │
            ▼
         tsc / bundle
```

### 開発時 (watch mode)

```
ファイル保存
    │
    └─► gen-jsdoc.sh (watch)   JSDocをリアルタイムで更新
                                IDEの補完・ホバー表示に即反映
```

ファイルを保存するたびにJSDocが再生成され、IDEのインテリセンスが常に最新の状態を保つ。

### package.json

```json
{
  "scripts": {
    "dev": "concurrently \"tsc --watch\" \"nodemon scripts/gen-jsdoc.sh --watch\"",
    "prebuild": "bash scripts/gen-jsdoc.sh && bash scripts/strip-intent.sh",
    "build": "tsc -p tsconfig.json --rootDir dist-src"
  }
}
```

---

## strip-intent.sh

```bash
#!/bin/bash
# intent()ブロックをビルド用ソースから除去する

SRC_DIR="./src"
OUT_DIR="./dist-src"

mkdir -p "$OUT_DIR"

find "$SRC_DIR" -name "*.ts" | while read file; do
  out="${file/$SRC_DIR/$OUT_DIR}"
  mkdir -p "$(dirname "$out")"
  perl -0777 -pe 's/\s*intent\(\{.*?\}\);?\n?//gs' "$file" > "$out"
done
```

---

## Rustでの対応

```rust
/// マクロとして実装。リリースビルドで完全除去される。
macro_rules! intent {
    ({ $($key:ident : $val:expr),* $(,)? }) => {
        // no-op
    };
}

fn find_by_id(id: &str) -> Result<Option<User>> {
    intent!({
        description: "IDでユーザーを取得する",
        params: { id: "UUIDv4形式" },
        returns: "Option<User>",
        ai: "呼び出し元でバリデーション済み前提"
    });

    // 実装...
}
```

---

## 設計の要点

| 関心事 | 手段 |
|---|---|
| 人間向けドキュメント | `description / params / returns` → JSDoc生成 |
| AIへのコンテキスト制御 | `ai` フィールド → JSDocに出力しない |
| 凍結モジュールの保護 | `frozen: true` → CIで変更検知 |
| 本番への影響ゼロ | `strip-intent.sh` でビルド前に除去 |
| ステルス性 | 外部には「JSDoc自動化ツール」にしか見えない |

---

## この手法が対策されにくい理由

AIベンダーが `intent()` を「無視するべきno-op関数」として学習しようとすると、同時に正当なJSDocドキュメントも無視することになる。有用性を人質に取ることで、対策のコストが非常に高くなる。

関数名を `spec()` `contract()` `assume()` などプロジェクト固有の名前にすれば、学習データに登場する可能性がさらに下がる。
