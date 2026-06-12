# services/sentiment.py
# Arabic Sentiment Analysis using a lightweight transformer model.
# Runs as a background task after review creation — non-blocking.

from transformers import pipeline
import threading

_sentiment_pipeline = None
_lock = threading.Lock()


def get_sentiment_pipeline():
    """Lazy-load the sentiment analysis pipeline (thread-safe)."""
    global _sentiment_pipeline
    if _sentiment_pipeline is None:
        with _lock:
            if _sentiment_pipeline is None:
                try:
                    _sentiment_pipeline = pipeline(
                        "sentiment-analysis",
                        model="CAMeL-Lab/bert-base-arabic-camelbert-da-sentiment",
                        truncation=True,
                        max_length=128,
                    )
                    print("[SENTIMENT] Model loaded successfully")
                except Exception as e:
                    print(f"[SENTIMENT] Failed to load model: {e}")
                    return None
    return _sentiment_pipeline


def analyze_sentiment(text: str) -> dict:
    """
    Analyze Arabic text sentiment.

    Returns:
        {"label": "positive"|"negative"|"neutral", "score": 0.0-1.0}
        or None if analysis fails.
    """
    if not text or len(text.strip()) < 3:
        return None

    try:
        pipe = get_sentiment_pipeline()
        if pipe is None:
            return None

        result = pipe(text[:512])  # Limit input length
        if result and len(result) > 0:
            raw_label = result[0]["label"].lower()

            # Normalize label to standard format
            if "pos" in raw_label:
                label = "positive"
            elif "neg" in raw_label:
                label = "negative"
            else:
                label = "neutral"

            return {
                "label": label,
                "score": round(result[0]["score"], 3),
            }
    except Exception as e:
        print(f"[SENTIMENT] Analysis error: {e}")

    return None
