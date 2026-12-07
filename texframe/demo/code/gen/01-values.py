#!/usr/bin/env python3
"""Values for \\genValue and \\genPercent: one JSON object per file"""
import json
import os
from pathlib import Path

out = Path(os.environ["TEXFRAME_GENERATED"]) / "values" / "experiment.json"
out.write_text(json.dumps({
    "accuracy": 0.912345,
    "loss": 0.04213,
    "learningRate": 0.0003,
    "epochs": 20,
    # Nested objects become dotted keys: dataset.name, dataset.size
    "dataset": {"name": "Shapes & Colors", "size": 12345},
}, indent=2) + "\n")
