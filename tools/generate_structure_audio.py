"""Deterministic original non-musical construction effects."""
import numpy as np
from generate_ambient_audio import RATE, OUT, noise, write, transient


def layered(seconds, events):
    y = np.zeros(round(seconds * RATE))
    for start, gain, sample in events:
        offset = round(start * RATE)
        end = min(len(y), offset + len(sample))
        y[offset:end] += gain * sample[:end-offset]
    return y


def creak(seconds, rise):
    t = np.arange(round(seconds * RATE))/RATE
    freq = (100 + 80*t/seconds) if rise else (180 - 80*t/seconds)
    phase = 2*np.pi*np.cumsum(freq)/RATE
    env = np.sin(np.pi*t/seconds)**1.5
    return (.36*np.sin(phase)+.13*np.sin(phase*2.02)+.24*noise(len(t),120,1800))*env


if __name__ == '__main__':
    OUT.mkdir(parents=True, exist_ok=True)
    write('structure_gate_open', layered(.68, [(0,.6,transient(.14,250,2300,.035,180)),(.06,1,creak(.52,True)),(.53,.35,transient(.13,120,1800,.04,110))]), .60)
    write('structure_gate_close', layered(.72, [(0,.75,creak(.48,False)),(.45,1,transient(.24,100,1500,.07,85))]), .68)
    write('structure_place', layered(.42, [(0,1,transient(.24,80,1700,.06,105)),(.15,.38,transient(.23,220,3000,.05,170))]), .65)
    write('structure_repair', layered(.52, [(0,1,transient(.17,180,4200,.035,380)),(.17,.8,transient(.17,180,4200,.035,410)),(.34,.75,transient(.17,180,4200,.035,330))]), .60)
    write('structure_break', layered(.84, [(0,1,transient(.35,250,4800,.11,95)),(.10,.55,transient(.34,400,5600,.09,220)),(.32,.65,transient(.42,90,2200,.14,72))]), .72)
    write('structure_chest', layered(.40, [(0,.55,transient(.12,450,4000,.03,420)),(.08,1,creak(.25,True)),(.26,.42,transient(.12,180,2200,.04,145))]), .50)
