# The offline simulator of SGS_IPU_SDK v1.2.2 is a 32-bit Python 3.7
# extension (Scripts/calibrator_custom/_offlinesim.cpython-37m-i386-linux-gnu.so),
# so it runs in a 32-bit Python. There is no 32-bit OpenCV wheel; the SDK only
# imports cv2 for input formats these models do not use (scripts/cv2.py).
FROM i386/python:3.7-slim-bullseye
RUN apt-get update -q && apt-get install -qy --no-install-recommends libgomp1 >/dev/null
RUN pip install -q --no-cache-dir numpy==1.21.6 joblib==1.0.1
