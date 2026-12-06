#!/usr/bin/env python3
"""Inventory a visual asset ZIP without extracting or modifying its contents."""
from __future__ import annotations
import argparse, collections, hashlib, json, pathlib, zipfile

LICENSE_HINTS = ("license", "licence", "copyright", "credits", "attribution", "readme", "notice")
IMAGE_EXTS = {".png", ".jpg", ".jpeg", ".webp", ".gif", ".bmp", ".tga", ".tif", ".tiff", ".svg", ".ase", ".aseprite"}
TEXT_EXTS = {".txt", ".md", ".html", ".htm", ".xml", ".json", ".yml", ".yaml", ".license"}

def safe_name(name: str) -> bool:
    p = pathlib.PurePosixPath(name.replace("\\", "/"))
    return not p.is_absolute() and ".." not in p.parts

def image_size(data: bytes, ext: str):
    try:
        from PIL import Image
        import io
        with Image.open(io.BytesIO(data)) as im:
            return {"width": im.width, "height": im.height, "frames": getattr(im, "n_frames", 1), "mode": im.mode}
    except Exception:
        return None

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--zip", required=True)
    ap.add_argument("--markdown", required=True)
    ap.add_argument("--json", required=True)
    args = ap.parse_args()
    archive = pathlib.Path(args.zip)
    raw = archive.read_bytes()
    sha256 = hashlib.sha256(raw).hexdigest()
    records, unsafe = [], []
    with zipfile.ZipFile(archive) as z:
        for info in z.infolist():
            if info.is_dir():
                continue
            name = info.filename
            if not safe_name(name):
                unsafe.append(name)
                continue
            ext = pathlib.PurePosixPath(name).suffix.lower()
            rec = {"path": name, "extension": ext or "(sem extensão)", "bytes": info.file_size}
            low = name.lower()
            rec["license_or_credit_candidate"] = any(h in pathlib.PurePosixPath(low).name for h in LICENSE_HINTS)
            if ext in IMAGE_EXTS:
                try:
                    rec["image"] = image_size(z.read(info), ext)
                except Exception as exc:
                    rec["image_error"] = str(exc)
            records.append(rec)
    ext_counts = collections.Counter(r["extension"] for r in records)
    images = [r for r in records if r["extension"] in IMAGE_EXTS]
    candidates = [r for r in records if r["license_or_credit_candidate"]]
    result = {
        "archive": archive.name, "archive_bytes": len(raw), "archive_sha256": sha256,
        "file_count": len(records), "image_count": len(images),
        "extension_counts": dict(sorted(ext_counts.items())),
        "license_credit_candidates": candidates, "unsafe_paths_skipped": unsafe,
        "files": records,
        "notes": [
            "Dimensões de imagem são obtidas por Pillow quando o formato é suportado.",
            "Candidatos de licença/créditos precisam de leitura manual; ausência de candidato não prova ausência de licença.",
            "O inventário não extrai, converte nem modifica o arquivo-fonte."
        ]
    }
    pathlib.Path(args.json).write_text(json.dumps(result, ensure_ascii=False, indent=2), encoding="utf-8")
    lines = [
        "# Inventário do pacote de arte",
        "",
        f"- Arquivo: `{archive.name}`",
        f"- Tamanho: {len(raw):,} bytes",
        f"- SHA-256: `{sha256}`",
        f"- Arquivos: {len(records)}",
        f"- Imagens/arquivos gráficos: {len(images)}",
        "",
        "## Quantidade por extensão",
        "",
        "| Extensão | Quantidade |",
        "|---|---:|",
    ]
    lines += [f"| `{k}` | {v} |" for k, v in sorted(ext_counts.items())]
    lines += ["", "## Arquivos de licença, créditos ou documentação candidatos", ""]
    lines += [f"- `{r['path']}` ({r['bytes']:,} bytes)" for r in candidates] or ["- Nenhum candidato encontrado pelo nome; isso não comprova ausência de licença."]
    lines += ["", "## Arquivos gráficos", "", "| Caminho | Formato | Dimensões | Quadros | Tamanho |", "|---|---|---:|---:|---:|"]
    for r in images:
        im = r.get("image") or {}
        dims = f"{im.get('width')} × {im.get('height')}" if im else "não identificado"
        frames = im.get("frames", "—")
        lines.append(f"| `{r['path']}` | {r['extension']} | {dims} | {frames} | {r['bytes']:,} B |")
    if unsafe:
        lines += ["", "## Caminhos ignorados por segurança", ""] + [f"- `{n}`" for n in unsafe]
    lines += ["", "## Observações", ""] + [f"- {n}" for n in result["notes"]]
    pathlib.Path(args.markdown).write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"Inventário concluído: {len(records)} arquivos, {len(images)} gráficos, {len(candidates)} candidatos a licença/créditos.")
if __name__ == "__main__":
    main()
