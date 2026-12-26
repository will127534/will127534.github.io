---
title: "Vintage notebook"
header:
  image: /assets/images/VintageNotebook/DSC5213.jpg
  teaser: /assets/images/VintageNotebook/DSC5213.jpg
  image_description: "The finished RP2350 notebook with its Sharp Memory LCD and KeebDeck keyboard"
toc: true
toc_sticky: true
---

## Introduction

Long story short, I got a few 6" Sharp Memory LCDs (LS060S2UD01) back in 2020, and I just love the low power consumption and fast refresh rate, plus the 800 × 600 resolution (the 8- or 16-bit parallel bus gives you 30 Hz!).

I’ve always wanted to build a small computer around this display and try to make it as power efficient as the panel itself. Back in 2020, I couldn’t find an easy low-power solution to run an OS, so I took a detour and made it into a [BLE dashboard](https://github.com/will127534/Adafruit_SHARP_Memory_Display_LS060S2UD01).

![The BLE dashboard](/assets/images/VintageNotebook/DSC09280.jpg)

So now it’s 2026, and after building the MP3/FLAC player, I noticed that the RP2350 is actually quite powerful. Maybe 150 MHz falls a bit short, but if you overclock it to 300 MHz and pair it with a lot of PSRAM and flash, can it run a vintage operating system? So I put together a quick dev board to see if the plan would work.

![The original dev board driving the 6-inch Sharp display](/assets/images/VintageNotebook/DSC5186.jpg)

Surprisingly well, actually, but now the problem is turning this into a laptop…

## System architecture

[![Vintage notebook hardware block diagram](/assets/images/VintageNotebook/VintageNotebook_Sysdiagram.png)](/assets/images/VintageNotebook/VintageNotebook_Sysdiagram.png)

## Overall design

![The notebook alongside the Sharp panels, dev board, keyboard and mainboard](/assets/images/VintageNotebook/DSC5177.jpg)

So first of all, the keyboard was difficult to select because the width of the display is somewhere between that of a netbook and a smartphone, so keyboards for either one don’t quite fit.

I tried using the keyboard from an Eee PC 701 (my first notebook, by the way, and a pretty awesome little PC). I even got the pinout mapped with this setup.

![Eee PC 701 keyboard and pinout test setup](/assets/images/VintageNotebook/DSC1616.jpg)

However, it was still too wide for the display and also kinda hard to design around. So I looked at my 2025 Hackaday badge, looked up the designer’s page, and saw the [KeebDeck Keyboard](https://www.solder.party/docs/keebdeck/keyboard/).

![The KeebDeck keypad and its packaging](/assets/images/VintageNotebook/DSC5198.jpg)

With the wonderful documentation, KiCad library, 3D models, and even a small reference keyboard design, I figured this was the keyboard to go with. Not to mention that the 2025 Hackaday badge’s keyboard feels really, really good to use, and I do love that click feedback.

Next up was mouse input. Originally I was planning to use a trackball (fun fact, I’ve been a trackball user since 2016), and I’d just gotten a tiny portable trackball mouse, the ELECOM bitra. When I bought this mouse in Japan, I also grabbed some replacement balls and rollers that I could use for this project.

However, the base would’ve been way thicker than I wanted it to be, especially with the batteries I decided to use later on.

So trackpad it is, but which trackpad?

Technically I could probably design one myself, but it turns out the controller might be a bit difficult to source. While doing some research, I found Azoteq’s trackpads on Mouser. Most of the ones I looked at just output gestures on GPIO pins (swipe up to trigger GPIO1, etc.). But there’s one model, the TPS48-P203-S, that comes preloaded with I²C firmware and can work as a proper trackpad. The size and shape matched what I wanted, so this was it.

![Azoteq TPS48 module next to the underside of the clickable trackpad](/assets/images/VintageNotebook/DSC5196.jpg)

For the batteries, I think this was pretty straightforward. I still had two Nokia BL-5Cs from back when I was reverse engineering the N91 hard drive. And when I designed the CF Microdrive MP3/FLAC player, I also got a few connectors for this battery.

![One of the two battery contact boards](/assets/images/VintageNotebook/DSC5193.jpg)
![Battery Door](/assets/images/VintageNotebook/DSC5254.jpg)


The rest is pretty straightforward also. I went with the RP2350B as the main MCU, plus 16 MB of PSRAM and 16 MB of flash, the ESP32-C3 as the Wi-Fi/BLE modem, and the CH334F as the USB 2.0 hub. Add a ton of power path switches, a 5 V step-up converter, and a 3.3 V DC-DC converter, and you’ve got the mainboard done.

![Close-up of the component side of the mainboard](/assets/images/VintageNotebook/DSC5187.jpg)

[![The mainboard layout in KiCad](/assets/images/VintageNotebook/PCB_kicad.jpg)](/assets/images/VintageNotebook/PCB_kicad.jpg)


Well, of course it’s easy to say that now, since I can offload a lot of the hardware design to agents. But I think the really interesting part is what I can do with agents for verification and validation.

For example, I can have the agent build a behavioral model of the power supply in ngspice and simulate what happens when I plug in another battery with a different voltage, pull out one of the batteries while the system is running, plug and unplug the USB cable, or turn on the 5 V boost converter with a bunch of capacitors on the USB ports. I can even have it compare six different ways of combining the two batteries and USB power before deciding which one to use.

But probably the most interesting one is that I can actually co-simulate the hardware with the firmware. Since I already have the firmware running on the dev board, I can have the agent build a virtual notebook on the PC, with simulated peripherals like the LCD, audio codec, PSRAM, USB hub and keyboard, and use the actual netlist exported from KiCad to connect everything together.

Thus, I can actually got System 7 booting to the desktop on the simulated hardware to double check the board design before I got the board send to the Fab.

Of course, there are still quite a few things that are much easier to verify on the actual hardware, like how far I can push the PSRAM clock, how is the SD card working at 50 MHz, or how much current the entire system actually draws. But that’s not blocking the actual HW to working properely and that is the most important goal and not needed to build a new hardware revision.

To me, design is always a search in a large problem space, and now I can have agents explore different directions at once while I pick the trade-offs I want. Once a design is downselected, LLM agents are also very useful for getting a design working in one manufacturing iteration by setting up various simulations an modeling. 

Can you do it in one shot with some text and a click of a button? No, I don’t think we’re there yet. At the time of writing, I haven’t been able to do it in one shot with Astra-6.3, Fable 5.2, or Opus 5.6. I still have to put quite a bit of effort into reviewing the layout, and pretty often I’ll go in and adjust the power planes, component placement, and especially the silkscreen myself.

But I can ask an agent to copy and paste parts of my old designs, like the RP2350 layout or the audio codec layout, and remix them. The resulting layout is actually pretty usable, and with some minor touch-ups, it totally meet the bar for me.

## Mechanical design

![In fusion360](/assets/images/VintageNotebook/casedesign.jpg)

Mechanical design is another area where LLMs help a lot. I’m not good at 3D modeling in the first place, and especially with this kind of project, you can’t really design the motherboard without designing the case in lockstep.

With 3D models of all the parts available, it’s quite trivial for an LLM to design a usable case. What I love the most is being able to optimize the same design for different manufacturing processes.

CNC, FDM, and SLM all have different requirements and limitations. So this came in pretty handy when I realized how expensive it would be to CNC the case out of transparent acrylic and decided to go with 3D printing instead, with a [very special filament](https://polarfilament.com/products/retro-platinum-pla-1kg-1-75mm) (vintage plastic color).

![vintage plastic filament](/assets/images/VintageNotebook/DSC4717.jpg)

Also, on the 3D printer side, since LLMs can do 3D modeling pretty well, I suddenly had a bunch of 3D models I wanted to print for various projects. I ended up upgrading from my MK3S to a P3C, and in three words, I love it.

![P3C and printed C cover](/assets/images/VintageNotebook/DSC5257.jpg)

Originally, the keyboard wasn’t recessed because of the limitations of the MK3S. But with Support for PLA and the capability to print with multiple filaments at the same time, I could recess the keyboard area on the C cover, so when the lid is closed, there are no gaps.

![Close-up of the recessed keyboard and the 3D-printed deck](/assets/images/VintageNotebook/DSC5208.jpg)

![Close-up of the print between the keys](/assets/images/VintageNotebook/DSC5069.jpg)

It’s still printed with a 0.4 mm nozzle, though, so if you zoom in on the keyboard deck, you can see a few small holes in the print. But taking the supports off in that area with the help of Support for PLA felt like magic. They just came right off.

![P3C and printed C cover](/assets/images/VintageNotebook/DSC5267.jpg)

Another challenge was picking the hinges. It would’ve been pretty simple to grab a notebook hinge, but then I’d have to make a 3D model of that part and figure out the torque. Thankfully, McMaster-Carr, the GOAT, has [one hinge that happens to be just right](https://www.mcmaster.com/1467A101/). They even provide the 3D model!

So with the PCB and case designed together, we’ve got the hardware done.

![The assembled notebook held in two hands, with both thumbs on the keyboard](/assets/images/VintageNotebook/DSC5206.jpg)

## Software

For software, it’s even simpler with the help of LLMs. People have already gotten an emulated 68K CPU running on a Pico, so getting *Bad Apple!!* playing on the original dev board was pretty straightforward (other than a lot of performance tuning for the player itself and the frame decompression so the entire video would fit in flash).

<blockquote class="twitter-tweet" data-media-max-width="800" data-theme="dark" data-align="center" data-dnt="true">
  <a href="https://twitter.com/will_whang/status/2046099146025971830">Watch Bad Apple!! on the original dev board (X)</a>
</blockquote>
<script async src="https://platform.twitter.com/widgets.js" charset="utf-8"></script>

The things I needed to add were battery, RTC, SD card, USB HID, Wi-Fi/BLE, and trackpad support.

For Wi-Fi, the ESP32-C3 emulates a modem, but for configuration I have a small app build for both System 7 and Win 3.1 to scan for and connect to a Wi-Fi hotspot plus keyboard backlight and BLE.

While the size of the trackpad is pretty good, it still feels a bit clunky because on the Mac you need to keep holding the button down to use the menus. So I also have it set up to pair with a BLE mouse.

### Macintosh

On the Mac side, I basically ended up targeting the PowerBook 100, with a 68000 CPU, 8 MB of RAM, and a 1-bit display. I also wanted the battery and suspend support, so when the lid sensor on my board detects the lid closing or opening, the Mac can go to sleep or wake up accordingly.

I did try emulating a 68030, but it didn’t really improve the usability, so I stick with the PowerBook 100.

![MacWeb displaying the Wikipedia article on the PowerBook 100](/assets/images/VintageNotebook/DSC5147.jpg)

But there are still a few differences here. I guess the fun one is that the PowerBook 100 used a lead-acid battery (not even NiMH), so I have to do some translation of the reported voltage to keep the battery icon happy.

Another one is the display resolution, 640 × 400 vs. 800 × 600, so we had to patch the ROM.

For debugging, I built some infrastructure to make my life a bit easier when working with agents and having them test the code. All the debug interfaces for the different subsystems are on the same connector at the back.

![The debug connectors between the hinges on the back of the notebook](/assets/images/VintageNotebook/DSC5218.jpg)

![The notebook hooked up to a Raspberry Pi 5 on the workbench](/assets/images/VintageNotebook/DSC5225.jpg)

Specifically, with UART and SWD connected to the RP2350, the debugger can inject I²C frames or USB HID events, dump the framebuffer to check the result, and sample the audio buffer. On Linux, we can also run the same emulator code we run on the RP2350 in a simulator to speed up development without having to reprogram the board every time we change the code. (It take ages to flash a 16MB code)

So the agents can debug the code and check the output themselves to make sure it works as expected, all through this debugging interface.

![A screenshot captured through the notebook’s debug interface](/assets/images/VintageNotebook/r1sglkab7l.png)

One last thing. Since MacWeb can’t display JPEGs inline on this setup, I basically have the ESP32-C3 act as a middleman and convert the images to black-and-white X bitmaps.

![MacWeb image conversion example](/assets/images/VintageNotebook/HyPhx1TWml.png)

![Another example of an image displayed in MacWeb](/assets/images/VintageNotebook/ry9Wzy6ZQg.png)

It sorta messes with the separation of the OSI layers, but resources on the Pico are limited (mostly because PSRAM access is a bit slow and there’s still not enough on-chip memory).

### Windows

![Windows 3.1 logo on the display](/assets/images/VintageNotebook/DSC5227.jpg)

![Windows 3.1 running on the notebook next to the trackball](/assets/images/VintageNotebook/DSC5136-3.jpg)

On the Windows side, I decided to emulate a 386 with a 387 math coprocessor to run MS-DOS 6.22 and Win 3.1. The minor issue is yet again the display resolution (640 × 480 vs. 800 × 600), and thankfully…

![Windows 3.1 source code release](/assets/images/VintageNotebook/SyvqXyTbXl.png)

Well, we can just patch that monochrome VGA driver (`VGAMONO.DRV`) now.

For DOS, though, we just scale the image up to fill the panel for the sake of simplicity. We also convert 256 colors to 2-bit grayscale with dithering to support this…

![DOS graphics on the Sharp display](/assets/images/VintageNotebook/ryglQ1pZ7l.png)

![Doom running on the Sharp display](/assets/images/VintageNotebook/DSC5236.jpg)

The panel itself actually supports 2-bit grayscale, but since I’m running both System 7 and Win 3.1 in 1-bit mode anyway, I only bothered adding 2-bit support for DOS games.

For 386 emulation, here’s the performance we got from the benchmarks with the RP2350 running at 300 MHz. I had Claude vibe code the emulator itself with tiny386 as a reference, because I did want to optimize it for the Cortex-M33. So this part is very much vibe coded, and I’ll let Claude explain itself.

#### What the emulation covers

- **CPU.** All 386 integer instructions, real, protected, and virtual 8086 modes, paging, gates, task switches, the I/O permission map, and single-stepping. A few later instructions are included (`BSWAP`, `XADD`, `CMPXCHG`, `CPUID`).
- **80387.** Implemented using integer arithmetic with 128-bit significands. Checked against a real x87 on 12.5 million test vectors. The only differences were within the accepted tolerances for transcendental instructions.
- **Not done.** Debug-register breakpoints, `RDTSC`, NMI, and code segment limit checks during sequential execution.
- **Lockstep against the reference machine.** Whole sessions (DR-DOS, Norton SI, Windows in standard and enhanced modes with DOS boxes) showed no differences in registers, flags, port traffic, RAM, or video memory.

#### What was done for speed, in order

| Step | Effect |
| --- | --- |
| Core code and tables in on-chip RAM instead of flash | 2.2–4.7× faster. From flash it ran at 0.75–1.6 million instructions/s. |
| One jump table per operand size, two-word lazy flags, and a 256-entry TLB that works on host pointers | 3.3–3.5 million instructions/s with the C loop |
| Main loop in Thumb-2 assembly (`fast.S`). It handles the common case and hands anything unusual to C. | 4.0–4.55 million instructions/s. `WIN /3` startup went from 8.5 s to 6.2 s. |
| Far calls, segment loads, and a stack shortcut | 65 → about 42 host instructions per guest instruction |
| Enhanced-mode shortcuts including a second-level TLB, TLB misses handled in assembly, and more handlers | 8–30% fewer host instructions, mostly in DOS boxes |
| Windows framebuffer treated as plain memory | Video writes skip the VGA logic |
| Long copies between PSRAM pages in bursts, drawing on the second core | Burst copies cut `WIN /S` startup time by 8%. Moving drawing to the second core saved 2–3%. |
| Operand routines that return host addresses, with real-mode `INT`/`IRET`, far transfers, and `MUL`/`DIV` in assembly | Norton SI index 30.1 → 39.4 |

#### Where it stands on the notebook

| Measure | Result | Reference |
| --- | --- | --- |
| Norton SI Computing Index | 39.4 | Compaq 386/33 = 34.7 |
| TOPBENCH score | 137 | 71–90 for a 386DX-33. The opcode and game timings are those of a slow DX-33. |
| Landmark 6.00 | CPU 80.7, FPU 41.3 | — |
| 3DBench 1.0 | 16.6 frames/s | 15.3–16.6 on a 386DX-40 with an ET4000 |
| *Doom* timedemo, grayscale, full panel | 8.5 frames/s | — |
| `WIN /3` startup / `WIN /S` startup | 5.3 s / 3.7 s | Originally 8.5 s / 6.1 s |

### Storage

For storage, the onboard 16 MB flash contains the System 7.1 startup disk and a fallback DR-DOS disk. For additional applications, MS-DOS 6.22, and Win 3.1, I have disk images on the SD card that the emulators mount when the card is detected.

![Boot menu](/assets/images/VintageNotebook/DSC5229.jpg)

And here is the youtube to showcase some basics.
{% include video id="xPC3KHEQ7Uw" provider="youtube" %}

## Conclusion

The files are now on [GitHub](https://github.com/will127534/RP2350-emulated-vintage-notebook) if you want them, including the 3D case design and the motherboard design. Also checkout the documentations for more details in to the software arch. 

But in conclusion, I do want to address the elephant in the room, which is vibe coding and now vibe designing hardware. As for my personal take on this, I’ll quote Steve Jobs.

> "I think if you do something and it turns out pretty good, then you should go do something else wonderful, not dwell on it for too long. Just figure out what's next."

I love agents and I love AI. However, it’s sad to see people trying to undercut or devalue someone else’s work by saying AI can now do X in a minute for Y dollars’ worth of tokens, when it took someone months of work (and sometimes they’re pointing to that person directly, which is like WTF are you doing).

Like, I get the point of showcasing the performance of an LLM, but you shouldn’t just keep generating the same things because they’re effortless (or they think it is effortless).

To me, AI doesn’t reduce the effort I put into a project. It amplifies the result. Slop isn't generated by AI, the people releasing it do. 

Having agentic AI help with design and coding got me thinking about what kinds of verification and validation systems we need and what we can actually build to get a design working in one manufacturing iteration. This is something I’ve always wanted to do properly but never had the time for, and in the past sometimes I got burn by either strict MCU pin mapping (in the year of 2026 why on earth do MCU doesn't adapt a internal GPIO matrix switches like Nordic did, we have 16nm MCU already) or UART TX/RX done in reversed, or the complex power path causing issues that either rework or a respin needed. Now everything possible to be simulated can be simulated, every capacitor value can be fine tuned and SPICE the shit out of the circuit.

On the software side, how do I loop in the actual hardware so the agents can test the software they write and I don’t end up with pure slop when I use it? How can I setup a workflow for the agents to test and spread out the work in parallel?

That is why I build the [SD card switcher](https://github.com/will127534/microSD-Switcher-Reader) to test the Raspberry Pi image on the real HW for camera drivers or libcamera stack.

![SD card switcher](/assets/images/VintageNotebook/DSC1934.jpg)

And with [PPK2](https://www.nordicsemi.com/Products/Development-hardware/Power-Profiler-Kit-2), [AD2](https://digilent.com/shop/analog-discovery-2-100ms-s-usb-oscilloscope-logic-analyzer-and-variable-power-supply/) and now [thunderscope](https://www.crowdsupply.com/eevengers/thunderscope), I can now loop in the HW to agents in a more creative way to stress test the code (Highly recommended to pick up PPK2 and PCBBite by the way).

![](/assets/images/VintageNotebook/DSC4712.jpg)
![](/assets/images/VintageNotebook/DSC4861.jpg)
![](/assets/images/VintageNotebook/DSC4877.jpg)

Now I can take a step back and explore more possibilities for a project idea first, and think harder about which trade-offs I’m going with. I want to use AI to refine and significantly improve what I can do, and I want to take on larger projects now.

I don’t know how 2027 will go, and the future is a bit murky. Claude is starting to clamp down on some use cases (I have an earthquake early warning ML model that Opus 5.6 has started refusing to work on), and ChatGPT is starting to lower my usage limits (not to mention how bad Astra is in general for long sessions). And the performance I can get out of local AI is still quite limited given the hardware I can afford in mid 2026.

But I do want to say that this year, agentic AI has been amazing. Opus 4.6 and now Opus 5.5 are what I’ve used for the majority of my work. It’s transformed my workflow, and I can’t wait for the next projects. Relatively this one is not difficult to do, and I hope the actually difficult ones can succeed and posted them in a blog soon...

![Evil Neuro staring at the Laptop](/assets/images/VintageNotebook/DSC5248.jpg)