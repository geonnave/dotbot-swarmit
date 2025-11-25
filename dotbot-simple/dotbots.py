import time

import click
from marilib.mari_protocol import MARI_BROADCAST_ADDRESS, MARI_NET_ID_DEFAULT, DefaultPayload, Frame
from marilib.marilib_cloud import MarilibCloud
from marilib.model import EdgeEvent, GatewayInfo, MariNode
from marilib.communication_adapter import MQTTAdapter
from dotbot_utils.protocol import Packet

from swarmit.protocol import PayloadType, PayloadStatus, register_parser
register_parser(PayloadType.SWARMIT_STATUS, PayloadStatus)


def on_event(event: EdgeEvent, event_data: MariNode | Frame | GatewayInfo):
    """An event handler for the application."""
    if event == EdgeEvent.NODE_DATA:
        try:
            packet = Packet.from_bytes(event_data.payload)
            if packet.payload_type != PayloadType.SWARMIT_STATUS:
                return
            print(f"{event_data.header.source:016X}", packet.payload.status, packet.payload.battery, packet.payload.pos_x, packet.payload.pos_y)
        except Exception as e:
            pass


@click.command()
@click.option(
    "--mqtt-url",
    "-m",
    type=str,
    default="mqtt://localhost:1883",
    show_default=True,
    help="MQTT broker to use",
)
@click.option(
    "--network-id",
    "-n",
    type=lambda x: int(x, 16),
    default=MARI_NET_ID_DEFAULT,
    help=f"Network ID to use [default: 0x{MARI_NET_ID_DEFAULT:04X}]",
)
def main(mqtt_url: str, network_id: int):
    """A basic example of using the MariLibCloud library."""

    mari = MarilibCloud(
        on_event,
        mqtt_interface=MQTTAdapter.from_url(mqtt_url, is_edge=False),
        network_id=network_id,
        main_file=__file__,
    )

    try:
        while True:
            mari.update()

            # mari.send_frame(MARI_BROADCAST_ADDRESS, DefaultPayload().to_bytes())

            time.sleep(1)

    except KeyboardInterrupt:
        pass
    finally:
        mari.close_tui()
        mari.logger.close()


if __name__ == "__main__":
    main()
