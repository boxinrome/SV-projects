import matplotlib.pyplot as plt
import numpy as np
import math as math

def contrast_brightness_function(x,k,b):
    y = k * (x - 128) + 128 + b
    y = math.floor(y)
    if y > 255:
        y = 255
    if y < 0:
        y = 0
    return y

def get_ans(xpoints, k, b):
    ans = np.array([contrast_brightness_function(xpoints_element, k, b) for xpoints_element in xpoints])
    return ans


k = 1.75
b = -17
xpoints = np.array(range(256))
ypoints = np.array([contrast_brightness_function(xpoints_element, k, b) for xpoints_element in xpoints])
plt.plot(xpoints, ypoints)
plt.show()