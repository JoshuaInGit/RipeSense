package io.github.edufolly.flutterbluetoothserial;

import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.lang.reflect.Method;
import java.util.UUID;
import java.util.Arrays;

import android.bluetooth.BluetoothAdapter;
import android.bluetooth.BluetoothDevice;
import android.bluetooth.BluetoothSocket;

public abstract class BluetoothConnection
{
    protected static final UUID DEFAULT_UUID = UUID.fromString("00001101-0000-1000-8000-00805F9B34FB");

    protected BluetoothAdapter bluetoothAdapter;
    protected ConnectionThread connectionThread = null;

    public boolean isConnected() {
        return connectionThread != null && connectionThread.requestedClosing != true;
    }

    public BluetoothConnection(BluetoothAdapter bluetoothAdapter) {
        this.bluetoothAdapter = bluetoothAdapter;
    }

    public void connect(String address, UUID uuid) throws IOException {
        if (isConnected()) {
            throw new IOException("already connected");
        }

        BluetoothDevice device = bluetoothAdapter.getRemoteDevice(address);
        if (device == null) {
            throw new IOException("device not found");
        }

        // Cancel discovery
        bluetoothAdapter.cancelDiscovery();
        
        BluetoothSocket socket = null;
        Exception lastException = null;
        
        // Try multiple connection methods
        String[] methods = {"reflection", "standard"};
        
        for (String method : methods) {
            try {
                if (method.equals("reflection")) {
                    // Use reflection - this is what Serial Bluetooth Terminal uses
                    Method m = device.getClass().getMethod("createRfcommSocket", int.class);
                    socket = (BluetoothSocket) m.invoke(device, 1);
                } else {
                    // Fallback to standard method
                    socket = device.createRfcommSocketToServiceRecord(uuid);
                }
                
                // Try to connect
                socket.connect();
                System.out.println("Connected using " + method + " method");
                break;
                
            } catch (Exception e) {
                lastException = e;
                if (socket != null) {
                    try { socket.close(); } catch (Exception ignored) {}
                    socket = null;
                }
            }
        }
        
        if (socket == null || !socket.isConnected()) {
            throw new IOException("Could not connect: " + (lastException != null ? lastException.getMessage() : "unknown error"));
        }

        connectionThread = new ConnectionThread(socket);
        connectionThread.start();
    }
    
    public void connect(String address) throws IOException {
        connect(address, DEFAULT_UUID);
    }
    
    public void disconnect() {
        if (isConnected()) {
            connectionThread.cancel();
            connectionThread = null;
        }
    }

    public void write(byte[] data) throws IOException {
        if (!isConnected()) {
            throw new IOException("not connected");
        }
        connectionThread.write(data);
    }

    protected abstract void onRead(byte[] data);
    protected abstract void onDisconnected(boolean byRemote);

    private class ConnectionThread extends Thread {
        private final BluetoothSocket socket;
        private final InputStream input;
        private final OutputStream output;
        private boolean requestedClosing = false;
        
        ConnectionThread(BluetoothSocket socket) {
            this.socket = socket;
            InputStream tmpIn = null;
            OutputStream tmpOut = null;
            try {
                tmpIn = socket.getInputStream();
                tmpOut = socket.getOutputStream();
            } catch (IOException e) {
                e.printStackTrace();
            }
            this.input = tmpIn;
            this.output = tmpOut;
        }

        public void run() {
            byte[] buffer = new byte[1024];
            int bytes;
            while (!requestedClosing) {
                try {
                    bytes = input.read(buffer);
                    if (bytes > 0) {
                        onRead(Arrays.copyOf(buffer, bytes));
                    }
                } catch (IOException e) {
                    break;
                }
            }
            try { if (output != null) output.close(); } catch (Exception e) {}
            try { if (input != null) input.close(); } catch (Exception e) {}
            onDisconnected(!requestedClosing);
            requestedClosing = true;
        }

        public void write(byte[] bytes) {
            try {
                output.write(bytes);
                output.flush();
            } catch (IOException e) {
                e.printStackTrace();
            }
        }

        public void cancel() {
            if (requestedClosing) return;
            requestedClosing = true;
            try { if (output != null) output.flush(); } catch (Exception e) {}
            if (socket != null) {
                try {
                    Thread.sleep(111);
                    socket.close();
                } catch (Exception e) {}
            }
        }
    }
}