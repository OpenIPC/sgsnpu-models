# onnx_i6e.py <model.onnx>: rewrites the model in place for SGS_IPU_SDK
# v1.2.2's converter, which looks every input of an op up by name: an omitted
# optional input (a Resize's roi, an empty name in opset 13) is a KeyError
# there. Each becomes a named empty tensor, which is what the converter takes
# for "none" (it checks for a shape of (0,)). The graph computes the same.
# Runs in the toolchain container.
import sys

import numpy as np
import onnx
from onnx import numpy_helper

path = sys.argv[1]
m = onnx.load(path)
g = m.graph
n = 0
for node in g.node:
    for i, name in enumerate(node.input):
        if name == "":
            empty = "%s_empty_%d" % (node.name or node.op_type, i)
            g.initializer.append(numpy_helper.from_array(np.zeros(0, np.float32), empty))
            node.input[i] = empty
            n += 1
if n:
    onnx.save(m, path)
print("%s: %d omitted inputs named" % (path, n))
