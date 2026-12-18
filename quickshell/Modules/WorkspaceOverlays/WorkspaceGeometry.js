function logicalSize(ipc, fallbackWidth, fallbackHeight) {
    if (!ipc?.width || !ipc.height)
        return { width: fallbackWidth, height: fallbackHeight };

    const scale = ipc.scale > 0 ? ipc.scale : 1;
    const rotated = (ipc.transform ?? 0) % 2 === 1;
    return {
        width: (rotated ? ipc.height : ipc.width) / scale,
        height: (rotated ? ipc.width : ipc.height) / scale
    };
}
