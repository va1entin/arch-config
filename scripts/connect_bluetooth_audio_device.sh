#!/usr/bin/env bash

# connect_bluetooth_audio_device.sh <mac address>

systemctl status bluetooth.service 2>&1 > /dev/null
if [ $? -ne 0 ]; then
    echo "bluetooth.service is $(systemctl is-enabled bluetooth.service) and not running."
    echo "Please make sure it's started successfully first."
    exit 1
fi

connected=1
while [ $connected -ne 0 ]; do
    btctl_output=$(bluetoothctl --timeout 5 connect "$1")
    if [[ $btctl_output == *br-connection-key-missing* || $btctl_output == *"not available"* ]]; then
        read -p "Issue with bluetooth connection key or device not paired yet. Please put device in pairing mode and press enter to continue... " -r
        echo "Removing device and trying to pair again..."
        {
            echo "power on"
            echo "agent NoInputNoOutput"
            echo "default-agent"
            echo "remove $1"
            echo "scan on"
            sleep 15
            echo "pair $1"
            sleep 10
            echo "quit"
        } | bluetoothctl
        bluetoothctl connect "$1"
    fi
    connected=$?
done
echo "Connected to bluetooth device successfully."

echo "Getting pipewire audio sink ID of connected device..."
while true; do
    id=$(pw-dump -N | jq '.[] | select((.info.props["media.class"]) == "Audio/Sink" and ( (.info.props["api.bluez5.address"]) == "'$1'") or ((.info.props["node.name"]) == "bluez_output.'$1'")) | .id')
    if [ -n "$id" ]; then
        echo "Audio sink ID found."
        break
    else
        sleep 1
    fi
done

echo "Setting connected device as default pipewire sink..."
wpctl set-default "$id"
