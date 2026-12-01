#!/usr/bin/env python3
import os
import vitis

XSA_PATH = os.path.abspath("ax7020b.xsa")
APP_NAME = "uart_app"
APP_SRC_DIR = os.path.abspath("src/uart_app")
PLATFORM_NAME = "ax7020b_platform"
DOMAIN_NAME = "standalone_domain"
CPU = "ps7_cortexa9_0"

client = vitis.create_client()
workspace = os.path.join(os.getcwd(), "vitis_ws")
client.set_workspace(workspace)
print(f"Workspace: {workspace}")

platform = client.create_platform_component(
    name=PLATFORM_NAME,
    hw_design=XSA_PATH,
    os="standalone",
    cpu=CPU,
)
print(f"Platform '{PLATFORM_NAME}' created.")

domain = platform.get_domain(name=DOMAIN_NAME)
if domain is None:
    domain = platform.add_domain(cpu=CPU, os="standalone", name=DOMAIN_NAME)
print(f"Domain '{DOMAIN_NAME}' active.")

domain.set_config(option="lib", param="xilffs", value=True)

app = client.create_app_component(
    name=APP_NAME,
    platform=PLATFORM_NAME,
    domain=DOMAIN_NAME,
    template="Empty Application",
)
print(f"Application '{APP_NAME}' created.")

if os.path.isdir(APP_SRC_DIR) and os.listdir(APP_SRC_DIR):
    app.import_sources(from_=APP_SRC_DIR, into=".")
    print(f"Sources imported from {APP_SRC_DIR}")
else:
    print("Source directory is empty or does not exist — skipping import.")

app.build()
print(f"Application '{APP_NAME}' built successfully.")

fsbl = client.create_app_component(
    name="zynq_fsbl",
    platform=PLATFORM_NAME,
    domain=DOMAIN_NAME,
    template="Zynq FSBL",
)
fsbl.build()
print("FSBL built.")