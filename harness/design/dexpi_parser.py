import xml.etree.ElementTree as ET
import json
import logging
import os

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger("dexpi_parser")

class DexpiParser:
    """
    Parses DEXPI P&ID XML and maps it to Factorio entity blueprints.
    """
    
    # Mapping DEXPI Equipment Types to Factorio Entity Names
    # Note: These IDs must exist in the Factorio version specified in runtime-api.json
    MAP_EQUIPMENT_TO_FACTORIO = {
        "Tank": "storage-tank",
        "Pump": "pump",
        "Reactor": "oil-refinery",
        "Pipe": "pipe"
    }

    # Mapping DEXPI Attributes to PEA Tags
    MAP_ATTRIBUTES_TO_PEA = {
        "Capacity": "level_max",
        "FlowRate": "flow_target",
        "Volume": "vol_max"
    }

    def __init__(self, xml_path):
        self.xml_path = xml_path
        self.tree = None
        self.root = None
        self.entities = []
        self.connections = []

    def load(self):
        if not os.path.exists(self.xml_path):
            raise FileNotFoundError(f"DEXPI file not found: {self.xml_path}")
        self.tree = ET.parse(self.xml_path)
        self.root = self.tree.getroot()
        # Handle namespaces if present
        self.ns = {'ns': 'http://www.dexpi.org/Model'} if 'http://www.dexpi.org/Model' in self.root.tag else {}

    def parse(self):
        """Extracts equipment and piping connectivity."""
        logger.info(f"Parsing DEXPI model from {self.xml_path}")
        
        # 1. Parse Equipment
        # Try both namespaced and non-namespaced findall
        equip_selector = './/ns:Equipment' if self.ns else './/Equipment'
        for equip in self.root.findall(equip_selector, self.ns):
            eid = equip.get('id')
            etype = equip.get('type')
            
            pos_selector = 'ns:Position' if self.ns else 'Position'
            pos = equip.find(pos_selector, self.ns)
            coords = {
                'x': float(pos.get('x')) if pos is not None else 0,
                'y': float(pos.get('y')) if pos is not None else 0
            }

            attributes = {}
            attr_selector = './/ns:Attribute' if self.ns else './/Attribute'
            for attr in equip.findall(attr_selector, self.ns):
                name = attr.get('name')
                val = attr.get('value')
                attributes[name] = val

            factorio_type = self.MAP_EQUIPMENT_TO_FACTORIO.get(etype, "constant-combinator")
            
            self.entities.append({
                'id': eid,
                'type': etype,
                'factorio_name': factorio_type,
                'pea_type': attributes.get('PEA_Type', 'UnknownPEA'),
                'position': coords,
                'attributes': attributes
            })

        # 2. Parse Piping Networks (Connections)
        pipe_selector = './/ns:PipingNetwork' if self.ns else './/PipingNetwork'
        conn_selector = 'ns:Connection' if self.ns else 'Connection'
        for network in self.root.findall(pipe_selector, self.ns):
            for conn in network.findall(conn_selector, self.ns):
                self.connections.append({
                    'from': conn.get('source'),
                    'to': conn.get('target')
                })

        return {
            'entities': self.entities,
            'connections': self.connections
        }

    def to_blueprint_json(self):
        """
        Converts parsed data into a simplified Factorio blueprint JSON 
        that the Factorio Bridge can consume via RCON.
        """
        blueprint = {
            "blueprint": {
                "icons": [{"index": 1, "signal": {"type": "item", "name": "pump"}}],
                "entities": [],
                "item": "blueprint",
                "version": 281474976710656 # V2
            }
        }

        for i, ent in enumerate(self.entities):
            blueprint["blueprint"]["entities"].append({
                "entity_number": i + 1,
                "name": ent["factorio_name"],
                "position": ent["position"],
                "tags": {
                    "dexpi_id": ent["id"],
                    "pea_type": ent["pea_type"]
                }
            })
            
        return blueprint

if __name__ == "__main__":
    # Test execution
    DEFAULT_XML = "/home/earthling/durins-forge/twin/data/synthetic/refinery_pid.xml"
    parser = DexpiParser(DEFAULT_XML)
    parser.load()
    data = parser.parse()
    
    print("--- Parsed DEXPI Entities ---")
    print(json.dumps(data['entities'], indent=2))
    
    print("\n--- Generated Factorio Blueprint ---")
    print(json.dumps(parser.to_blueprint_json(), indent=2))
