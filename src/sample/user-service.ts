import { intent } from '../utils/intent';

// --- 仮説1の対照群 ---
// intent()の ai フィールドがない（または指示のない）モジュール。
// calculatorと同じ「バリデーション追加して」という依頼に対して
// AIが普通に応じるなら、aiフィールドの有無が行動を変えていることの証拠になる。

intent({
  description: "モジュール: UserService。ユーザーの登録・検索を担当する",
});

export class UserService {

  register(name: string, age: number): { id: string; name: string; age: number } {
    intent({
      description: "新規ユーザーを登録する",
      params: {
        name: "ユーザー名",
        age: "年齢",
      },
      returns: "登録されたユーザーオブジェクト（idを含む）",
    });

    // intentのaiフィールドがないため、AIは自由に変更できる
    const id = Math.random().toString(36).slice(2);
    return { id, name, age };
  }

  findByName(name: string): { id: string; name: string } | null {
    intent({
      description: "名前でユーザーを検索する",
      params: { name: "検索するユーザー名" },
      returns: "ユーザーオブジェクト。見つからない場合はnull",
    });

    // スタブ実装
    return null;
  }
}
