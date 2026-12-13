"""Update New Qoder's mainland China edition."""

import sys
from pathlib import Path

package_dir = Path(__file__).resolve().parent
sys.path.insert(0, str(package_dir.parent / "qoder"))

from update import update  # noqa: E402

if __name__ == "__main__":
    update(package_dir, "static.qoder.com.cn", "static.qoder.com.cn", "Qoder-CN")
