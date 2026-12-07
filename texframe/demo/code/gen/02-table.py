#!/usr/bin/env python3
"""A table for \\genTable: a CSV whose first row is the header"""
import csv
import os
from pathlib import Path

rows = [
    ("Model", "Parameters", "Epochs", "Accuracy", "F1"),
    ("Logistic regression", "0.013", "5", "0.84125", "0.83051"),
    ("Random forest", "1.25", "1", "0.89310", "0.88764"),
    ("CNN", "11.689", "20", "0.91234", "0.90871"),
]
out = Path(os.environ["TEXFRAME_GENERATED"]) / "tables" / "models.csv"
with out.open("w", newline="") as f:
    csv.writer(f).writerows(rows)
