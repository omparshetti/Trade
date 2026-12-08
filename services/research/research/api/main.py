from fastapi import FastAPI

app = FastAPI(title="Equity Desk Research", version="0.1.0")


@app.get("/health")
def health() -> dict[str, str]:
    return {"status": "up"}
