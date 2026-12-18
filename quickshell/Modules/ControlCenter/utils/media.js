// A preference belongs to this card. Never pause another player or change the session pin.
function selectPlayer(players, active, preferred) {
    if (preferred) {
        const match = players.find(p => p.identity === preferred && p.isPlaying && p.trackTitle);
        if (match)
            return match;
    }
    if (active?.trackTitle)
        return active;
    return players.find(p => p.isPlaying && p.trackTitle) ?? null;
}

// In the stacked layout, reserve the transport and progress rows before sizing the square.
function coverSize(width, height, inset, narrow, progress, controlsHeight, spacing, percent) {
    const reserved = narrow ? (progress ? 18 + spacing : 0) + (controlsHeight ? controlsHeight + spacing : 0) : 0;
    const textWidth = narrow ? 64 : 175;
    const available = Math.min(height - 2 * inset - reserved, width - 3 * inset - textWidth);
    const maximum = narrow ? Math.min(available, 72) : available;
    const scale = Number.isFinite(percent) ? Math.max(50, Math.min(100, percent)) / 100 : 1;
    return Math.max(20, Math.floor(maximum * scale));
}
