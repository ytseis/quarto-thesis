from pathlib import Path
from runpy import run_path


extensions = Path(__file__).resolve().parent / "_extensions"
# A local `quarto use template` can install the extension without its owner directory.
for directory in (extensions / "ytseis", extensions):
    layout = directory / "quarto-thesis" / "docx" / "layout.py"
    if layout.is_file():
        run_path(str(layout), run_name="__main__")
        break
else:
    raise SystemExit("Cannot find quarto-thesis/docx/layout.py in _extensions")
