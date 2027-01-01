---
title: "Camera Development Updates for 2026"
excerpt: "A year of playing with global shutters, Quad Bayer, autofocus and FPGAs, plus a few ways to see how far I can push a Raspberry Pi 5."
header:
  image: /assets/images/CameraDevelopment2026/camera-boards.jpg
  teaser: /assets/images/CameraDevelopment2026/camera-boards.jpg
  image_description: "Two global shutter camera boards side by side on the bench"
toc: true
toc_sticky: true
---

## Introduction

To be honest, I’m pretty lazy when it comes to writing long-ass blog posts or any kind of documentation, but it’s been so long since my last camera blog post that I wanna document something at the end of 2026. This’ll be sort of a rundown of the things I’ve done, a bit more organized way than my Twitter feed.

## Calibration

So this was kinda the main issue I had before. I didn’t really have a good way to calibrate my camera sensors and come up with the tuning files, so I’ve been trying to put together the setup I need to get a workflow going.

The main reason this is difficult is the light source. D50 and D65 are both based on daylight. While the incandescent bulb is the easiest one to do, getting an artificial sun in your chamber is kinda hard.

And it’s not for lack of trying, either.

![Yuji Lighting NormLite D50 and D65 reference bulbs on the bench](/assets/images/CameraDevelopment2026/reference-bulbs.jpg)

I bought the reference bulbs from [YujiLEDs](https://store.yujiintl.com/), like their CRI 98 D50/5000 K Standard Illuminant LED Bulb and the D65 ones, but the color is still off when I use them to generate the calibration files.

So in the end, I decided to move the setup out into the actual sun, along with the [Datacolor LightColor Meter](https://www.datacolor.com/spyder/products/lightcolor-meter/).

![Outdoor calibration setup with the camera facing a color chart and the older light meter beside it](/assets/images/CameraDevelopment2026/outdoor-calibration.jpg)

(The one in the photo is actually an older meter I bought on Amazon. It saturates in direct sunlight. I’m using the Datacolor one now.)

The thing is, the Datacolor LightColor Meter can log the readings on my phone. Under the midday sun, the color temperature doesn’t change much, and that’s going to be our 5500 K reference.

The key here, though, is twilight. The color temperature changes rapidly, so this is where I set up a time-lapse and log the data from the color meter. Then in post-processing, I can pick out the frames at the color temperatures I need to generate the tuning files.

[![Twilight meter readings from the IMX294 time-lapse. Color temperature rises from 9,930 K to 11,220 K between the two highlighted frames.](/assets/images/CameraDevelopment2026/twilight-cct.png)](/assets/images/CameraDevelopment2026/twilight-cct.png)

*I took these two frames about 7½ minutes apart. In that time, the color temperature went up by 1,290 K and the light dropped from about 100 lux to 35 lux.*

I still need an incandescent bulb for tuning at around 2700 K, but I think this is working quite well.

## Global shutter sensors

Global shutter sensors are one type of image sensor I’ve always wanted to get my hands on, and when I saw an opportunity to snag a few large, recycled global shutter sensors for cheap, I grabbed them in a heartbeat.

### GMAX4002

The first one I went with was the [GMAX4002](https://github.com/will127534/gmax4002-breakout), and with the leaked datasheet, I was able to get it up and running.

{% include figure image_path="/assets/images/CameraDevelopment2026/gmax4002.jpg" alt="GMAX4002 on its green breakout board with the trigger wires attached" caption="My first Gpixel board. The trigger signal comes in through the wires on the left." %}

This was my first time trying Gpixel’s image sensors, so let’s just say there were a few things I had to get used to. The first thing I realized was that I needed to drive the sensor externally, i.e., if you don’t send it a 30 Hz trigger signal, it won’t send out frames at 30 fps.

This is both good and bad. Setting the exposure and frame rate is as straightforward as generating a PWM signal, but you kinda need something else on the board to generate that signal. And on a global shutter sensor board that needs a shitload of decoupling capacitors, that’s not so straightforward to add more circuits.

<figure>
  <iframe width="560" height="315" style="display: block; width: 100%; aspect-ratio: 16 / 9; height: auto; border: 0;" src="https://www.youtube-nocookie.com/embed/cdhxaaCYhbM" title="GMAX4002 on the Raspberry Pi 5" loading="lazy" referrerpolicy="strict-origin-when-cross-origin" allow="encrypted-media; picture-in-picture; fullscreen" allowfullscreen></iframe>
  <figcaption><a href="https://youtu.be/cdhxaaCYhbM">Watch the GMAX4002 test on YouTube</a></figcaption>
</figure>

### GMAX3412

So with some experience with the GMAX4002, I decided to go with the [GMAX3412](https://github.com/will127534/GlobalEye), a large 1.1-inch type 4K global shutter sensor. And what’s even better is that the full GMAX3412 datasheet was the first result on Google, straight from Gpixel’s website.

Also, this time I had an MSPM0 MCU on the board to generate the timing signals for it.

{% include figure image_path="/assets/images/CameraDevelopment2026/globaleye.jpg" alt="Two GlobalEye boards showing the GMAX3412 and the timing circuitry on opposite sides" caption="GlobalEye v0.9" %}

Now, there’s a bit more to it than just adding an MCU to drive the clock. Or I guess it was more of a miscalculation on my part. Most of the PWM generators used 16-bit timers, which isn’t that great when you’re using it to drive camera. So I messed around in CCS trying to figure out a way to chain the 16-bit timers together and use the ISR to drive the output signals. 16-bit doesn't have enough resolution if you go long exposure, or your exposure step is too wide to accomdate the long exposure requirements. I have like a very complex chained interrupt setup with software driven GPIO initially in the early revision so I can use a lower cost MSPM0 chip but in the end, I just respun the board and used an higher end MCU with a 32-bit timer. ¯\\\_(ツ)\_/¯

{% include figure image_path="/assets/images/CameraDevelopment2026/globaleye-revision.jpg" alt="Front and back of the revised GlobalEye boards, still in the PCB panel" caption="The respin, still in the panel." %}

<figure>
  <iframe width="560" height="315" style="display: block; width: 100%; aspect-ratio: 16 / 9; height: auto; border: 0;" src="https://www.youtube-nocookie.com/embed/J_Mvx6Y6Drg" title="GMAX3412 Test 2" loading="lazy" referrerpolicy="strict-origin-when-cross-origin" allow="encrypted-media; picture-in-picture; fullscreen" allowfullscreen></iframe>
  <figcaption><a href="https://www.youtube.com/watch?v=J_Mvx6Y6Drg">Watch the GMAX3412 test on YouTube</a></figcaption>
</figure>

### SC910GS

Gpixel sensors are hard to come by, so I’d also been looking at other options. While doing some research, I found that the [SC910GS](https://github.com/will127534/ShutterEye) was a viable option. It’s also a 1.1-inch type sensor, with a slightly lower resolution at your normal 4K video (the GMAX3412 can do 4096 x 3072, while the SC910GS does your typical 3840 × 2160). So I grabbed a few to give them a try.

![Front and back of the black ShutterEye SC910GS camera board](/assets/images/CameraDevelopment2026/shuttereye.jpg)

This SmartSens sensor does generate its own timing, but the datasheet I got is incomplete, lmao. It’s missing quite a few crucial things like frame rate control, so initially I had it up and running at a fixed 30 fps.

Thankfully, this wasn’t the only sensor in the series I could find a datasheet for. After cross-checking with the SC410GS datasheet and fiddling around with the registers, I finally managed to get it all working. How to use the GPIO pins is still a mystery to me, though.

Also before we end the session for global shutter sensor, I just want to say that they are quite power hungry indeed, and the capacitors requirements are way more then rolling shutter. I can even feel the heat going off the board and have to swap analog rail LDOs from SOT23 to DFN for better thermal dissapation.

## RP1 overclock

This is when I started trying to overclock the RP1 past 333 MHz to squeeze out more ISP performance. If you do the math, 333 MHz at two pixels per clock is 666 Mpix/s, which is roughly 80 fps at 4K before overhead. The IMX585 can already do 4K at 90 fps, and some of the sensors I’ll introduce later can push the ISP even harder.

The problem is that the 333 MHz clock is divided down from a 1 GHz VCO in the RP1, and we’re limited to integer dividers. That’s where the stock 200 MHz comes from (1 GHz / 5), and the highest I could get it to run with that setup was 1 GHz / 3.

The VCO is also the source of other clocks, like 125 MHz for Ethernet, 50 MHz for audio, etc. So I tried to reconfigure the VCO to, say, 1.25 GHz and keep the other clock outputs the same, with no success.

And this is where this came into play…

![The SD card switcher plugged into a Raspberry Pi 5](/assets/images/CameraDevelopment2026/sd-switcher.jpg)

This was about the time AI agents came into the picture for me. I built the SD card switcher above so I could have Codex brute-force the kernel changes and try to get past 333 MHz.

The main reason I couldn’t get it working manually was that I was trying to reconfigure the entire clock tree in one go. Turns out the order in which you change the clocks matters quite a bit.

So the trick was to temporarily switch the system clock over to the external oscillator, reconfigure the VCO to 2 GHz, then switch it back to 400 MHz. And the funny thing is, we ended up doing all this with just a dtoverlay by abusing the initialization sequence of Ethernet, DMA and USB.

Here’s the [RP1 overclock tool](https://github.com/will127534/rp1-overclock-tool) for 333 MHz. The 400 MHz experiment is in [my Gists](https://gist.github.com/will127534) under `rp1-400mhz.dtso`.

## Some other interesting sensors and experiments

### IMX700

So I’m sure you’re familiar with my StarlightEye/OneInchEye/FourThirdsEye lineup. I was getting kinda bored with them and wanted to try some interesting smartphone sensors, so I picked up an IMX700 module which is an RYYB sensor.

![IMX700 phone camera module beside a second module mounted on the breakout board](/assets/images/CameraDevelopment2026/imx700.jpg)

The module supplier didn’t give me much info other than the initialization registers for a fixed 4K 60 fps output. But with the help of less restrictive models like Opus 4.6, I can basically point the model to a smartphone that uses this chip and have it pull the register settings and modes out of the firmware.

What’s even more interesting is that, being a smartphone sensor, it has phase-detection autofocus (PDAF). And what’s even, even more interesting is that, being a high-end smartphone sensor, it has all-pixel PDAF. So I followed how the IMX708 (Raspberry Pi Camera Module 3) uses the PDAF data for autofocus and got the IMX700 data piped into the same process.

So what do you get if you replace the two green pixels in a Bayer pattern with yellow ones and you don't have the token to convert it back to normal Bayer and send it to ISP as normal?

[![ColorChecker crops matched using the gray patches. Left, IMX294 in normal binned Bayer mode. Right, IMX700 RYYB processed as Bayer. The red patch looks orange on the right.](/assets/images/CameraDevelopment2026/imx294-bayer-imx700-ryyb.png)](/assets/images/CameraDevelopment2026/imx294-bayer-imx700-ryyb.png)
*ColorChecker crops matched using the gray patches. Left, IMX294 in normal binned Bayer mode. Right, IMX700 RYYB processed as Bayer. The red patch looks orange on the right*


### IMX492… Is this an IMX294?

On the [FourThirdsEye](https://github.com/will127534/FourThirdsEye) side of things, I’d always wanted to try out the IMX492. Everything I could find pointed to it being pin-to-pin compatible with the FourThirdsEye’s IMX294, with a 47 MP output instead of the usual ~4K image. However, at the time I wasn’t confident enough to make such an expensive purchase, so I just kept window-shopping.

One of the FourThirdsEye users, [Malcolm-Jamal Wilson](https://camerahacksbymalcolmjay.com/products/monochrome-waist-level-camera), was interested enough in the IMX492 that they contacted Soho and managed to get some more data on the sensor. That convinced me this was going to work, so I bought one and tried it on my FourThirdsEye board.

It looks exactly the same as the IMX294, the sensor circuit is exactly the same as the IMX294’s, and the driver… works as if it’s an IMX294…????

Also try to read the number backwards.

So it turns out the IMX294 is Quad Bayer while the color IMX492 is normal Bayer but fundmentally the chip layer is the same, which makes for some pretty fun ways of using both sensors, if you ask me.

On the one hand, by driving the IMX294 like an IMX492, I can pull the native Quad Bayer raw data out of the IMX294. And with the magic of tokens, I can get it remosaiced as if it were a higher-resolution Bayer sensor.

On the other hand, I can drive the monochrome version of the IMX492 like an IMX294 and get a binned image at roughly 4K, so I get a higher frame rate through that 1.7 Gbps/lane bottleneck.

The work on this is in the new [IMX294/IMX492 driver](https://github.com/will127534/imx294-imx492-v4l2-driver) and the [`qbc-pisp-handler` branch of my libcamera fork](https://github.com/will127534/libcamera/tree/qbc-pisp-handler).

So how much more detail do you actually get out of the IMX294 in Quad Bayer mode?

In the 12-bit binned mode I’m getting 3792 × 2824 (10.7 MP). With the full Quad Bayer readout and software remosaic I get 8432 × 5648 (47.6 MP). The full readout also sees a bit more on the sides, so I cropped both shots down to the same two spots.

[![IMX294 crops of a tripod scale and QR code. The numbers and the gaps between the squares are clearer in the remosaiced QBC shot on the right.](/assets/images/CameraDevelopment2026/imageqa-imx294-resolution.png)](/assets/images/CameraDevelopment2026/imageqa-imx294-resolution.png)

Other then the image quality, I also need to make sure auto exposure (AE) and auto white balance (AWB) worked in Quad Bayer (QBC) mode, since I’m doing the stats in software. So I ran the same test in the normal binned mode with the hardware stats for comparison.

First I turned the LED panel down from 100% to 25%. Then I left the brightness at 25% and changed the color temperature from 5500 K to 3000 K.

[![ImageQA traces showing the IMX294’s exposure and white balance settling more slowly in Quad Bayer mode than in binned mode.](/assets/images/CameraDevelopment2026/imageqa-imx294-response.png)](/assets/images/CameraDevelopment2026/imageqa-imx294-response.png)

*The orange curves are QBC and the green ones are binned. The top plot is auto exposure and the bottom one is auto white balance.*

I also ran into an issue where the image would go completely black in QBC mode once the exposure got past about 90 ms. Turns out I had to use the IMX492’s minimum shutter register value for the IMX294 in QBC mode too, that's kind of the issue we want to capture here, the one that is not ovbious in pure software testing will show.

### Bayer removal

So I had JLCPCB mount the IMX283 sensors for one batch of OneInchEye boards. When I got them back, there was this weird cloudy spot on the cover glass. It looked like condensation, but it didn’t seem to be water. I’d asked JLCPCB to bake the components before soldering, and I suspect that had something to do with it.

<figure>
  <a href="/assets/images/CameraDevelopment2026/DSC7838.jpg"><img src="/assets/images/CameraDevelopment2026/DSC7838.jpg" alt="Cloudy patch in the middle of the IMX283 cover glass" loading="lazy" width="3000" height="2444" style="height: auto;"></a>
</figure>

I couldn’t really use that batch, so I figured I might as well try removing the Bayer filter.

First, I designed a little fixture to open up the sensor, kinda like a CPU delidding tool.

<figure>
  <a href="/assets/images/CameraDevelopment2026/DSC3984.jpg"><img src="/assets/images/CameraDevelopment2026/DSC3984.jpg" alt="Sensor in the screw-driven opening fixture with the cracked lid beside it" loading="lazy" width="3000" height="2000" style="height: auto;"></a>
</figure>

Turns out I had much better luck getting the glass off in one piece when I used a heat gun set to 350 °C to soften the glue.

<figure>
  <a href="/assets/images/CameraDevelopment2026/DSC7877.jpg"><img src="/assets/images/CameraDevelopment2026/DSC7877.jpg" alt="Blade under the edge of the IMX283 cover glass" loading="lazy" width="3000" height="2000" style="height: auto;"></a>
</figure>

You can still see that weird cloudy spot on the glass after I took it off.

<figure>
  <a href="/assets/images/CameraDevelopment2026/DSC7889.jpg"><img src="/assets/images/CameraDevelopment2026/DSC7889.jpg" alt="Cloudy mark on the removed cover glass" loading="lazy" width="3000" height="2000" style="height: auto;"></a>
</figure>

Sometimes, if you’re really lucky, the top layer of ceramic comes off too.

<figure>
  <a href="/assets/images/CameraDevelopment2026/DSC7956-Edit.jpg"><img src="/assets/images/CameraDevelopment2026/DSC7956-Edit.jpg" alt="Exposed IMX283 die with the upper ceramic layer removed" loading="lazy" width="9346" height="6099" style="height: auto;"></a>
</figure>

To remove the Bayer color filter array (CFA), I figured the safer option for me was to try dissolving it in a dimethyl sulfoxide (DMSO) solution. That didn’t quite do the trick on its own, so I ended up doing some chemical mechanical polishing, a.k.a. scraping the sensor with a toothpick.

I actually kept the sensor powered on and streaming while I polished it, just so I could see how I was doing… Here’s the time-lapse.

<figure>
  <iframe width="560" height="315" style="display: block; width: 100%; aspect-ratio: 16 / 9; height: auto; border: 0;" src="https://www.youtube-nocookie.com/embed/_k3WE16tJc0" title="Removing the Bayer filter from an IMX283, time-lapse" loading="lazy" referrerpolicy="strict-origin-when-cross-origin" allow="encrypted-media; picture-in-picture; fullscreen" allowfullscreen></iframe>
  <figcaption><a href="https://youtu.be/_k3WE16tJc0">Watch the Bayer removal time-lapse on YouTube</a></figcaption>
</figure>

Here’s my first try. You can see I was kinda playing it safe around the edges.

<figure>
  <a href="/assets/images/CameraDevelopment2026/DSC7918-Edit.jpg"><img src="/assets/images/CameraDevelopment2026/DSC7918-Edit.jpg" alt="First attempt at removing the Bayer filter, with a strip of color left around the edges" loading="lazy" width="3000" height="2538" style="height: auto;"></a>
</figure>

And yes, if you scrub too hard, you’ll damage the sensor.

<figure>
  <a href="/assets/images/CameraDevelopment2026/DSC7929-Edit.jpg"><img src="/assets/images/CameraDevelopment2026/DSC7929-Edit.jpg" alt="Fine scratches on the sensor surface after too much polishing" loading="lazy" width="3000" height="2529" style="height: auto;"></a>
</figure>

But after a few tries, I think the results speak for themselves.

<figure>
  <a href="/assets/images/CameraDevelopment2026/DSC7955.jpg"><img src="/assets/images/CameraDevelopment2026/DSC7955.jpg" alt="IMX283 after polishing, with the filter removed almost to the edges" loading="lazy" width="3000" height="2828" style="height: auto;"></a>
</figure>

To be honest, looking back at this in 2026, I probably wouldn’t bother now that the IMX492, IMX06A and IMX585 all have native monochrome versions. But what I love about the IMX283 is the balance between resolution, frame rate and sensor size. That’s why I use it for solar imaging.

## Software

### libcamera

And while we’re at it, let’s talk about the work on the libcamera stack too.

So because of the Quad Bayer work on the IMX294 and the fact that the Raspberry Pi’s ISP can’t handle the QBC format, I had to add a remosaic layer to the libcamera stack. The Pi 5’s camera hardware is split into a front end (CFE in the RP1) and a back end (in the SoC), so the idea is to convert the Quad Bayer raw data back to normal Bayer raw and send it to the back end.

The front end also generates the statistics for auto white balance (AWB) and auto exposure (AE). So basically, I use the CFE as a raw CSI-2 data collector, redo the CFE’s statistics in software in libcamera, and send the remosaiced image to the back end.

The challenge for me was figuring out how to validate all this, since it involves the AWB and AE algorithms. There’s also the performance optimization needed to get it running fast enough, and the quality of the remosaic itself.

So I set up a QA test chamber with a BLE-controllable LED panel and a calibration chart. That way I can vary both the light level and the color temperature and have ImageQA check how AE and AWB respond and whether they oscillate. The chart also gives me some idea of how much detail I’m getting out of the remosaic.

{% include figure image_path="/assets/images/CameraDevelopment2026/lighting-bench.jpg" alt="Two camera modules facing a color chart with an adjustable LED panel between them and the chart" caption="Here’s what the lighting setup looked like on my bench." %}

And given that I already had the whole QA setup, I thought I might as well tackle the 14-bit and 16-bit issue too. The problem is similar. The raw data comes through fine, but the CFE can’t generate the stats properly for those two bit depth. So the same trick applies here, and I can have that layer do the stats in software.

As such, this work also fixes the 14-bit modes on the IMX294/IMX492 and the 16-bit ClearHDR mode on the IMX585. (And again, while I was at it, I also got the compressed 12-bit ClearHDR mode working by readjusting the curve in software, so now I can get a live view with AE and AWB working too.)

### ImageQA

So with all these sensors, every time I change something in the driver or libcamera, I kinda need to go back and check if I broke anything in the other modes.

That’s what I use ImageQA for. I can have it go through the sensor modes, check the actual frame rates, vary the exposure and gain, switch back and forth between modes, etc. With the BLE-controlled LED panel in the test chamber, I can also change the lighting while the camera is running and see how it reacts. There are quite a bunch of combinations of rpicam-apps beheivor or picamera2 that we need to make sure the driver doesn't break them. Things like rpicam-still will use lower resolution to do AWB/AE and then switch to higher resolution to capture, or frame rate request vs actual framerate.

[![IMX585 ImageQA captures in 4K RAW10, 4K RAW12, 1080p RAW12 and Clear HDR, including 12-bit CCMP, 16-bit linear and a test with the mono tuning file.](/assets/images/CameraDevelopment2026/imageqa-imx585-modes.png)](/assets/images/CameraDevelopment2026/imageqa-imx585-modes.png)

*Here’s the IMX585 in RAW10, RAW12 and Clear HDR. For the last shot, I used the mono tuning file on the color sensor.*

[![IMX428 ImageQA exposure and gain sweeps with a thumbnail and measured brightness for each step.](/assets/images/CameraDevelopment2026/imageqa-imx428-exposure.png)](/assets/images/CameraDevelopment2026/imageqa-imx428-exposure.png)

*On the monochrome IMX428, I swept the exposure time from 250 µs to 32 ms, then the gain from 1× to 32×.*

[![IMX269 captures from rpicam-apps and Picamera2 with a table comparing exposure, gain, brightness and white balance.](/assets/images/CameraDevelopment2026/imageqa-imx269-stacks.png)](/assets/images/CameraDevelopment2026/imageqa-imx269-stacks.png)

*On the IMX269, rpicam-apps and Picamera2 both settled on exactly the same exposure time, 14,998 µs.*

And I think this is a good time to talk about kernel drivers.

### Kernel drivers

So I tried to upstream my [IMX585 driver](https://github.com/will127534/imx585-v4l2-driver). Given how similar it is to the other STARVIS 2 drivers, I figured that once I got it upstream, I could quickly strip out features like ClearHDR and upstream the IMX662/IMX678 drivers as well.

But the problem is that ClearHDR needs a few new V4L2 controls, and the reviewers weren’t happy with adding them for one specific sensor. So I kept stripping features out of the driver I sent for review, to the point where I didn’t think it was worth maintaining two different drivers when I wasn’t going to use the upstream one anyway.

So for now I’m not going to upstream any of my driver work. I don’t think it’s worth it, lmao. For a lot of the sensors I work on, I run into things like V4L2 not having a format flag for a Quad Bayer array, or the ClearHDR controls needing a much broader review to get them added, while I’m just playing with the sensors.

In general, I think upstreaming is more of a people game, which I’m not good at.

Right now I’m using my own custom V4L2 controls for ClearHDR, and I’ve added things like high and low conversion gain (HCG/LCG) and black level controls. In QBC mode, the driver sets a flag in one of the custom controls to tell my libcamera branch to use the QBC processing pipeline.

### Frame rate mismatch

This has been bugging me for a while. I asked for 30 fps on the IMX585 in 4K RAW12, so why was I getting 30.01 fps? On most of my Sony sensors, HMAX is the number of clock cycles per line and VMAX is the number of lines per frame, including blanking. The sensor clock runs at 74.25 MHz, so the math is pretty simple.

**Frame rate = 74,250,000 / (HMAX × VMAX)**

By default, libcamera keeps HMAX as low as possible to minimize the rolling shutter “jelly” effect. That leaves the driver with just VMAX to play with.

In this mode, HMAX was 472. To get 30 fps, I’d need 5243.6 lines per frame. Well, I can’t have 0.6 of a line, and the driver rounds VMAX down to an even number. So I got 5,242 lines, or 30.0094 fps. There’s my 30.01.

So now what I have done is for a fixed frame rate, my IMX585 helper in libcamera now searches for an HMAX and VMAX pair, keeping HMAX as low as it can. It then sets the horizontal and vertical blanking accordingly.

One more annoying bit. rpicam-apps passes the **frame duration** to libcamera in whole microseconds, so 30 fps comes in as 33,333 µs. I’ve already lost that last ⅓ µs. To get it back, I check whether the request is within 1 µs of the frame duration for an integer rate like 24, 30 or 60 fps. If so, I use the exact period for the search. That way I don’t accidentally round 29.97 fps up to 30.

For 30 fps, I ended up with HMAX = 495 and VMAX = 5,000. That works out to **exactly 30 fps**. Readout takes about 5% longer, but let’s be honest, I’ll take a little more jelly for addtional 1 second after an hour of recoding.... I guess?

[![IMX585 frame timing and readout skew at eight requested frame rates. The calculated error is zero at 24, 25, 30, 50 and 60 fps. At 30 fps the readout takes 14.40 ms, up 4.9%.](/assets/images/CameraDevelopment2026/imx585-frame-timing.png)](/assets/images/CameraDevelopment2026/imx585-frame-timing.png)

All this work above is in [my libcamera fork](https://github.com/will127534/libcamera/tree/qbc-pisp-handler).

### Other platforms

With the SD card switcher board, I thought, well, I might as well brute-force the camera driver bring-up on other platforms too.

{% include figure image_path="/assets/images/CameraDevelopment2026/radxa-q6a.jpg" alt="IMX585 connected to the Radxa Dragon Q6A through the 31-pin to 22-pin ribbon adapter" caption="The Dragon Q6A with the IMX585. You can see the little adapter in the middle." %}

The Q6A uses a Qualcomm chipset and already had libcamera support, so getting the IMX585 up and running was pretty easy. The CPU was doing about 12.5 fps at 1080p on the two-lane connector.

But I also wanted to see if I could get an agent to brute-force its way through Qualcomm’s ISP stack (CamX). I ended up using the IMX577 tuning file as a starting point and porting over the black level, white balance curve and color correction matrices from my Raspberry Pi IMX585 tuning file.

What’s kinda interesting is that I got 4K RAW12 input at 60 fps working both ways on the four-lane connector. With libcamera I had the GPU doing the debayering and the CPU doing the stats. With Qualcomm’s hardware ISP I had to turn off a few noise reduction and sharpening blocks to get the processed output up from about 51 fps to 60 fps.

{% include figure image_path="/assets/images/CameraDevelopment2026/radxa-a7s.jpg" alt="Radxa Cubie A7S with the camera and SD card switcher connected" caption="The Cubie A7S, with the SD card switcher on the right." %}

As for the Cubie A7S with its Allwinner A733, yes, brute-forcing it worked there too.

I still haven’t figured out how I want to use either board, though, and it’s kinda annoying to need an adapter board to go from their 31-pin four-lane MIPI connector to the Pi’s 22-pin connector.

However, the C-PHY support on the Q6A might be interesting…

## Future things

### IMX06A

I’ve been eyeing this sensor for a while because, to me, it’s essentially a newer IMX283. It’s the same 1-inch format, but this one comes from Sony’s smartphone lineup, with 50 MP, all-pixel PDAF and fast readout.

Thankfully, Soho was able to get me some samples to play with, and I picked them up in person while I was visiting Japan.

![totally unrelated image](/assets/images/CameraDevelopment2026/DSC2731.jpg)
*Totally unrelated image of Extinct Media Museum*

![The 50 MP IMX06A on its green MIPI breakout board](/assets/images/CameraDevelopment2026/imx06a.jpg)

The board layout was straightforward, and so was the kernel driver bring-up at this point, so the goal was to push the limits of the Raspberry Pi 5.

The reason I say push the limits is that this sensor, coming from the smartphone lineup, supports a D-PHY link speed of up to 4.5 Gbps/lane and can do 720p at 960 fps. The link speed is also fairly tunable, so I hooked it up with a 15 cm FPC cable to see how far I could push the Pi 5.

From what I’d seen, the limit was around 1.9 Gbps/lane. With the IMX06A’s D-PHY skew calibration turned off, I was able to get up to 2.112 Gbps/lane without errors. That still leaves quite a bit of sensor performance on the table, but this is that poor 28 nm RP1 we’re talking about, specced at 1.5 Gbps/lane. So I think 274 fps at 1080p and 505 fps at 720p are still pretty good.

What's more interesting is that, the sensor has its own test pattern generator, but at 2.208 Gbps/lane the color bars matched the test pattern bit for bit, but I was already getting bad pixels in actual images.

[![IMX06A 720p test frames at 2.112, 2.208 and 2.304 Gbps per lane. ImageQA counted 0, 5 and 4,957 transient errors, respectively.](/assets/images/CameraDevelopment2026/imageqa-imx06a-link.png)](/assets/images/CameraDevelopment2026/imageqa-imx06a-link.png)

*720p at three different link speeds. ImageQA counted the errors over eight raw frames at each speed. The frame rate was measured separately.*

I can’t really tell the first two apart just by looking at them. But at 2.208 Gbps/lane, ImageQA caught five pixels that went dark for a single frame each. At 2.304 Gbps/lane, that jumped to 4,957 events over eight frames.

The rest of the numbers are in the [IMX06A driver README](https://github.com/will127534/imx06a-v4l2-driver).

As for PDAF, one thing I found interesting is that, unlike the IMX708 and IMX700, this sensor doesn’t give you the processed PDAF data you can pipe into upstream libcamera for autofocus. It only outputs the actual [raw PDAF data](#imx06a-focus).

Which is both good and bad, because the more PDAF data you stream, the less bandwidth you have for the image stream. And now you kinda need to do that processing in software, which adds overhead. But raw PDAF is kinda… fun?

![IMX06A breakout board mounted behind a Canon lens using the CEF168 adapter](/assets/images/CameraDevelopment2026/imx06a-ef.jpg)

So I hooked up the IMX06A to [Pinefeat’s CEF168 EF-to-C-mount adapter](https://github.com/pinefeat/cef168) and used it to control a 24 mm Canon lens. That way I can basically do what a normal smartphone or a newer mirrorless camera can do when it comes to tap to focus.

<figure>
  <video id="imx06a-focus" poster="/assets/images/CameraDevelopment2026/imx06a-focus.jpg" style="aspect-ratio: 16 / 9; scroll-margin-top: 5rem;" controls playsinline preload="metadata" width="100%" aria-label="Watch the IMX06A focus test with raw PDAF data · 17 seconds">
    <source src="/assets/images/CameraDevelopment2026/imx06a-focus.mp4" type="video/mp4">
  </video>
  <figcaption><a href="/assets/images/CameraDevelopment2026/imx06a-focus.mp4">Watch the IMX06A focus test with raw PDAF data · 17 seconds</a></figcaption>
</figure>

Well, `rpicam-apps` didn’t support tap to focus, so here we go with a new branch, `touch-focus`.

<figure>
  <video controls playsinline preload="metadata" width="100%" aria-label="IMX06A tap-to-focus demo with PDAF · 23 seconds">
    <source src="/assets/images/CameraDevelopment2026/imx06a-pdaf-autofocus.mp4" type="video/mp4">
  </video>
  <figcaption><a href="/assets/images/CameraDevelopment2026/imx06a-pdaf-autofocus.mp4">IMX06A tap-to-focus demo with PDAF · 23 seconds</a></figcaption>
</figure>

## Zynq dev board

I got a cheap Zynq module off eBay years ago, but I never had the time to go through the layout because of things like MIO configuration and SerDes lane allocation. Thankfully, we now have agents smart enough to figure that out for me, so I had one design a camera dev board around this module.

<figure>
  <video controls playsinline preload="metadata" width="100%" aria-label="The agent working on the Zynq camera board layout · 10-second montage">
    <source src="/assets/images/CameraDevelopment2026/zynq-pcb-layout.mp4" type="video/mp4">
  </video>
  <figcaption><a href="/assets/images/CameraDevelopment2026/zynq-pcb-layout.mp4">The agent working on the Zynq camera board layout · 10-second montage</a></figcaption>
</figure>

I still had to clean up the result myself, but again, the agent could help me validate the PCB pinout in Vivado and run simulations to check the design before I sent the board out for assembly.

{% include figure image_path="/assets/images/CameraDevelopment2026/zynq-first-light.jpg" alt="Zynq carrier with its copper heatsink, camera and display showing a color chart" caption="Getting a picture out of the Zynq board." %}

This is a newer version of Zynq, the Zynq UltraScale+ MPSoC, packed with 16 lanes of SerDes and a bunch of capable high-speed GPIOs. So I was able to fit quite a few ports on the board.

- 2 × four-lane MIPI D-PHY
- 1 × 12-lane sub-LVDS
- 1 × eight-lane SLVS-EC (SerDes)
- 2 × four-lane M.2 from the PL and 1 × two-lane M.2 from the PS
- DisplayPort and USB 3 from the PS over USB-C
- Gigabit Ethernet, USB 2.0 and UART

The whole thing runs off a 12 V input.

The goal of this board is to bring up different sensors, so I can start working on SLVS-EC and sub-LVDS sensors. To test those two interfaces, I finally got off my ass and assembled the IMX269 sub-LVDS sensor board and an IMX294 board, this time in SLVS-EC mode.

{% include figure image_path="/assets/images/CameraDevelopment2026/fourthirdseye-slvsec.jpg" alt="FourThirdsEye SLVS-EC board on a hot plate, with the connector along the right edge" caption="The SLVS-EC version of the FourThirdsEye board." %}

{% include figure image_path="/assets/images/CameraDevelopment2026/imx269.jpg" alt="IMX269 mounted on the black sub-LVDS sensor board" caption="The IMX269 sub-LVDS board." %}

Bring-up is pretty straightforward nowadays. I can have agents go through the datasheets, crank out the code and test it on live hardware with the QA setup.

So I dug an IMX428 out of my parts bin and gave that a try too.

![Monochrome IMX428 sensor on its green SLVS-EC breakout board](/assets/images/CameraDevelopment2026/imx428.jpg)

With the bringup done on the larger FPGA boards, I got the subLVDS and SLVS-EC IP done, I can now put that into some other FPGA boards...
For both SLVS-EC and sub-LVDS cameras, I also have a little adapter board for the Pi 5…

{% include figure image_path="/assets/images/CameraDevelopment2026/tang-primer-bridge.jpg" alt="Sipeed Tang Primer 25K mounted on the SLVS-EC to MIPI adapter" caption="The SLVS-EC adapter, with the Tang Primer 25K plugged into it." %}

So once I’ve got the sensor up and running on the Zynq and all the modes working, I can use that as a reference to get these two adapters working, bridge both interfaces to CSI-2 and use the sensors on the Pi 5.

{% include figure image_path="/assets/images/CameraDevelopment2026/pi-bridge-test.jpg" alt="Pi 5 test rig with a micro-coax cable running from the camera to the FPGA adapter" caption="The camera, adapter and Pi 5 on the bench." %}

Both adapter boards use a low-cost FPGA module from Sipeed. It supports sub-LVDS natively, but for SLVS-EC I basically had to implement clock and data recovery (CDR) in gateware and push the limits of this FPGA module a bit.

It’s not really stable at 2.3 Gbps/lane (something like one line lost every 10 minutes in some of my tests), but if I downclock the sensor a bit to around 2 Gbps/lane, I think it’s usable.

Also, just for fun, I hooked the IMX06A up to the Zynq board to try to max out the MIPI speed.

![The IMX06A lens assembly and Zynq carrier mounted together for testing](/assets/images/CameraDevelopment2026/zynq-imx06a.jpg)

It turns out that above 2.5 Gbps/lane, since the sensor uses a newer D-PHY standard, it adds things like a preamble before the packet. So I had to get rid of the off-the-shelf receiver and vibe-code my own receiver IP. In the end I got it up to 3.84 Gbps/lane, which gave me 960 fps at 720p.

<figure>
  <video controls playsinline preload="metadata" width="100%" aria-label="IMX06A UFO test at 960 fps, played back at 60 fps (16× slow motion) · 48 seconds, scaled to 960 × 540">
    <source src="/assets/images/CameraDevelopment2026/imx06a-960fps.mp4" type="video/mp4">
  </video>
  <figcaption><a href="/assets/images/CameraDevelopment2026/imx06a-960fps.mp4">IMX06A UFO test at 960 fps, played back at 60 fps (16× slow motion) · 48 seconds, scaled to 960 × 540</a></figcaption>
</figure>

At 960 fps I can only do short clips, as the sensor resets after about 10 seconds. For longer runs I got 837 fps at 720p.

Now I can basically have my own entire ISP pipeline on this board and do fancy stuff like 3D LUTs, denoising, QBC remosaicing, etc.

But the main purpose, and this is going to come in very handy in the future, is to bring up sensors where the pinout isn’t clear. I hope the tests work out so I can share more, but you can probably imagine a few sensor modules out there where it’s pretty easy to figure out the power rails and then you’re stuck trying to figure out the lanes or the protocol. With the FPGA being reprogrammable, I can try out different pin mappings pretty easily.

## Conclusion

I think overall, with the help of LLM agents, sensor bring-up has gotten quite a bit easier. They’re also very powerful for reverse engineering (RE).

For example, with the IMX06A, you can use the smartphone version as a reference and have an LLM dig into the phone firmware to find out which modes they’re using and the register settings for those modes. That’s how I got the 4×4 binning modes working for 1080p and 720p, which weren’t even documented in the datasheets I had. At 1080p I can keep almost the full width of the sensor, while 720p is a tighter crop.

With the FPGA board I have now, I think RE is going to get very interesting in the coming days. And even if the newer models refuse to do RE, I can roll back to, say, Opus 4.6. It’ll very happily do it for me, and it’s efficient enough too. (Like, seriously, we’re not looking at heavily locked-down code or anything crazy.)

I have a few RE projects kicking off now, so we’ll see how it goes!

<!-- Photo of the image sensors -->
