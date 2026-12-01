# The SDK's calibrator_custom.utils imports cv2 and calls setNumThreads at
# import; it uses cv2 for nothing else these models need (RGBA/BGRA inputs).
# There is no 32-bit OpenCV wheel for the simulator's 32-bit Python.
def setNumThreads(n):
    pass
