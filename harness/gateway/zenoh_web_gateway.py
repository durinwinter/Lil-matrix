import asyncio
import json
import logging
import os
from fastapi import FastAPI, WebSocket, WebSocketDisconnect
from fastapi.responses import HTMLResponse
import zenoh

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger("zenoh_gateway")

app = FastAPI(title="Durins-Forge Zenoh-Web Gateway")

# Zenoh Session
# Will connect to the router specified in ZENOH_ROUTER env var (or local)
Z_ROUTER = "tcp/127.0.0.1:7447"
z_session = None

class ConnectionManager:
    def __init__(self):
        self.active_connections: list[WebSocket] = []

    async connect(self, websocket: WebSocket):
        await websocket.accept()
        self.active_connections.append(websocket)

    def disconnect(self, websocket: WebSocket):
        self.active_connections.remove(websocket)

    async broadcast(self, message: str):
        for connection in self.active_connections:
            await connection.send_text(message)

manager = ConnectionManager()

def zenoh_listener(sample):
    """Callback for Zenoh messages."""
    payload = {
        "key": str(sample.key_expr),
        "value": sample.value.payload.decode('utf-8'),
        "timestamp": sample.timestamp.to_rfc3339() if hasattr(sample.timestamp, 'to_rfc3339') else str(sample.timestamp)
    }
    # Need to run broadcast in the event loop
    asyncio.create_task(manager.broadcast(json.dumps(payload)))

@app.on_event("startup")
async def startup_event():
    global z_session
    logger.info(f"Connecting to Zenoh Router: {Z_ROUTER}")
    conf = zenoh.Config()
    conf.insert_json5(zenoh.config.CONNECT_KEY, json.dumps([Z_ROUTER]))
    z_session = zenoh.open(conf)
    
    # Subscribe to all PEA telemetry
    logger.info("Subscribing to pea/**/tel/**")
    z_session.declare_subscriber("pea/**/tel/**", zenoh_listener)

@app.on_event("shutdown")
def shutdown_event():
    if z_session:
        z_session.close()

@app.websocket("/ws/telemetry")
async def websocket_endpoint(websocket: WebSocket):
    await manager.connect(websocket)
    try:
        while True:
            # Keep connection alive, though we mostly push data
            data = await websocket.receive_text()
            # Could handle UI commands here (e.g. "START SCENARIO")
    except WebSocketDisconnect:
        manager.disconnect(websocket)

@app.get("/", response_class=HTMLResponse)
async def get():
    ui_path = "/app/ui/index.html"
    if not os.path.exists(ui_path):
        # Fallback if running outside container
        ui_path = "harness/ui/index.html"
    
    with open(ui_path, "r") as f:
        return f.read()

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8080)
