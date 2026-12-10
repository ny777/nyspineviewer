/**
 * BD2 立绘流水线（bd2_pc_illust_pipeline.py）打包清单解析。
 *
 * 流水线产出的 zip 根目录含 _skin_manifest.json：角色名（ship）、类别
 * （category：spine/static）、版本（variant：normal/censored）与立绘条目
 * （zip 内目录名 / painting / 类别中文标签）。导入时读取用于：
 *  1) 按角色名（ship）合并分组（同角色多个包归入同一组）；
 *  2) 模型显示名加类别中文前缀（如「主立绘·char000001」）；
 *  3) 静态立绘图集包（category=static）识别。
 * 解析失败或缺少 skins 条目一律返回 null，调用方按「无清单」回退常规导入行为。
 */

/** manifest 顶层原始结构（JSON.parse 单次断言归一用）。 */
interface SkinManifestRaw {
  ship?: Object;
  category?: Object;
  variant?: Object;
  skins?: Array<SkinEntryRaw>;
}

/** manifest 立绘条目原始结构。 */
interface SkinEntryRaw {
  name?: Object;
  painting?: Object;
  kind_label?: Object;
}

/** manifest 立绘条目（归一后）。 */
export class SkinManifestEntry {
  /** zip 内目录名（pack_group 的 dir_name）。 */
  name: string = '';
  /** 立绘资源名（painting）。 */
  painting: string = '';
  /** 类别中文标签（主立绘/Ultimate/约会立绘/特别立绘）。 */
  kindLabel: string = '';
}

/** BD2 打包清单（归一后）。 */
export class SkinManifest {
  /** 角色中文名（导入分组名）。 */
  ship: string = '';
  /** spine / static。 */
  category: string = '';
  /** normal / censored。 */
  variant: string = '';
  /** 版本中文标签（普通版/审查版），未识别为空。 */
  variantLabel: string = '';
  entries: Array<SkinManifestEntry> = new Array<SkinManifestEntry>();

  /** 按 zip 内目录名查条目：先匹配 name，回退 painting，均大小写不敏感；未命中返回 null。 */
  findEntryByDirName(dirName: string): SkinManifestEntry | null {
    const lower = dirName.toLowerCase();
    for (const entry of this.entries) {
      if (entry.name.length > 0 && entry.name.toLowerCase() === lower) {
        return entry;
      }
    }
    for (const entry of this.entries) {
      if (entry.painting.length > 0 && entry.painting.toLowerCase() === lower) {
        return entry;
      }
    }
    return null;
  }
}

/** 流水线版本 → 中文标签（与 bd2_pc_illust_pipeline.py 的 VARIANT_LABEL 对齐）。 */
const VARIANT_LABELS: Record<string, string> = {
  'normal': '普通版',
  'censored': '审查版'
};

/**
 * 解析 _skin_manifest.json 文本。
 * 非 JSON、缺少 skins 条目或全部条目无效时返回 null。
 */
export function parseSkinManifest(jsonText: string): SkinManifest | null {
  let raw: SkinManifestRaw;
  try {
    raw = JSON.parse(jsonText) as SkinManifestRaw;
  } catch (err) {
    return null;
  }
  if (raw === null || !Array.isArray(raw.skins)) {
    return null;
  }
  const manifest = new SkinManifest();
  if (typeof raw.ship === 'string' && raw.ship.trim().length > 0) {
    manifest.ship = raw.ship.trim();
  }
  if (typeof raw.category === 'string' && raw.category.trim().length > 0) {
    manifest.category = raw.category.trim();
  }
  if (typeof raw.variant === 'string' && raw.variant.trim().length > 0) {
    manifest.variant = raw.variant.trim();
    const label = VARIANT_LABELS[manifest.variant];
    if (typeof label === 'string' && label.length > 0) {
      manifest.variantLabel = label;
    }
  }
  for (const entryRaw of raw.skins) {
    if (entryRaw === null) {
      continue;
    }
    const entry = new SkinManifestEntry();
    if (typeof entryRaw.name === 'string' && entryRaw.name.trim().length > 0) {
      entry.name = entryRaw.name.trim();
    }
    if (typeof entryRaw.painting === 'string' && entryRaw.painting.trim().length > 0) {
      entry.painting = entryRaw.painting.trim();
    }
    if (typeof entryRaw.kind_label === 'string' && entryRaw.kind_label.trim().length > 0) {
      entry.kindLabel = entryRaw.kind_label.trim();
    }
    if (entry.name.length > 0 || entry.painting.length > 0) {
      manifest.entries.push(entry);
    }
  }
  if (manifest.entries.length === 0) {
    return null;
  }
  return manifest;
}
