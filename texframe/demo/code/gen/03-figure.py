#!/usr/bin/env python3
"""A figure for \\genFigure, drawn at the column width of the active style"""
import math

import texframe as tf

epochs = range(1, 21)
train = [0.95 - 0.45 * math.exp(-e / 4) for e in epochs]
valid = [0.91 - 0.40 * math.exp(-e / 5) for e in epochs]

# texframe:begin plot
fig, ax = tf.figure()
ax.plot(epochs, train, label="Training")
ax.plot(epochs, valid, label="Validation", linestyle="--")
ax.set_xlabel("Epoch")
ax.set_ylabel("Accuracy")
ax.legend()
tf.save(fig, "training")
# texframe:end plot
# TODO: a demo todo for `just todo` to list (delete it)
