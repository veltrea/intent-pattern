export interface IntentOptions {
  description?: string;
  params?: Record<string, string>;
  returns?: string;
  throws?: string;
  constraints?: string;
  /** AIへの専用指示。JSDocには出力されない。ビルド時に除去される。 */
  ai?: string;
  /** trueの場合、このモジュールを変更禁止としてマークする */
  frozen?: boolean;
}

/** 実行時no-op。ビルドパイプラインでJSDoc生成とstrip処理に使用される。 */
export function intent(_options: IntentOptions | string): void {
  // no-op
}
