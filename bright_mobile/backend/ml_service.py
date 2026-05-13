import cv2
import numpy as np
from sklearn.cluster import KMeans
from PIL import Image
import io

def get_dominant_colors(image_bytes, k=3):
    # Convert bytes to image
    nparr = np.frombuffer(image_bytes, np.uint8)
    img = cv2.imdecode(nparr, cv2.IMREAD_COLOR)
    img = cv2.cvtColor(img, cv2.COLOR_BGR2RGB)
    
    # Resize to speed up
    img = cv2.resize(img, (100, 100))
    
    # Reshape
    img_flat = img.reshape((-1, 3))
    
    # K-Means
    kmeans = KMeans(n_clusters=k, n_init=10)
    kmeans.fit(img_flat)
    
    colors = kmeans.cluster_centers_.astype(int)
    labels = kmeans.labels_
    
    # Calculate proportions
    counts = np.bincount(labels)
    total = len(labels)
    proportions = counts / total
    
    results = []
    for i in range(k):
        results.append({
            'rgb': colors[i].tolist(),
            'proportion': float(proportions[i])
        })
        
    # Sort by proportion
    results.sort(key=lambda x: x['proportion'], reverse=True)
    return results

def hex_to_rgb(hex_val):
    # Support both int and string
    if isinstance(hex_val, int):
        # Extract RGB from 0xAARRGGBB
        r = (hex_val >> 16) & 0xFF
        g = (hex_val >> 8) & 0xFF
        b = hex_val & 0xFF
        return [r, g, b]
    return [0, 0, 0]

def color_distance(rgb1, rgb2):
    return np.sqrt(np.sum((np.array(rgb1) - np.array(rgb2))**2))
