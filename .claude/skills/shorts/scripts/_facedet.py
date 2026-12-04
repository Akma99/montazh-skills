"""Face detector shim: MediaPipe legacy API if present, else OpenCV Haar cascade.

Newer mediapipe builds (like the one in the cloud container) have no
`mp.solutions`, so we fall back to OpenCV, which returns results in the
same shape (`.detections[i].location_data.relative_bounding_box`).
"""
from types import SimpleNamespace


def make_detector(min_confidence=0.5):
    try:
        import mediapipe as mp
        return mp.solutions.face_detection.FaceDetection(
            model_selection=1, min_detection_confidence=min_confidence)
    except (ImportError, AttributeError):
        return _OpenCVDetector()


class _OpenCVDetector:
    def __init__(self):
        import cv2
        self.cv2 = cv2
        self.cascade = cv2.CascadeClassifier(
            cv2.data.haarcascades + "haarcascade_frontalface_default.xml")

    def process(self, rgb):
        cv2 = self.cv2
        h, w = rgb.shape[:2]
        gray = cv2.cvtColor(rgb, cv2.COLOR_RGB2GRAY)
        min_side = max(24, int(min(w, h) * 0.06))
        faces = self.cascade.detectMultiScale(
            gray, scaleFactor=1.1, minNeighbors=6, minSize=(min_side, min_side))
        dets = []
        for (x, y, fw, fh) in faces:
            box = SimpleNamespace(xmin=x / w, ymin=y / h, width=fw / w, height=fh / h)
            dets.append(SimpleNamespace(
                location_data=SimpleNamespace(relative_bounding_box=box), score=[1.0]))
        return SimpleNamespace(detections=dets or None)

    def close(self):
        pass
