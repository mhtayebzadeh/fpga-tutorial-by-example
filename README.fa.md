[English](README.md) | **فارسی**

<div dir="rtl">

# آموزش FPGA با برد Mojo V3

پروژه‌های ساده و قدم‌به‌قدم برای کسی که تازه با FPGA شروع کرده. هر پوشه یک پروژه‌ی مستقل با آموزش و کد است.

برد: **Mojo V3** یا **Mojo Plus** با تراشه‌ی Spartan-6 XC6SLX9. پروژه‌ها روی Mojo Plus آزمایش می‌شوند.

## پروژه‌ها

| پروژه | چه یاد می‌گیریم | سطح | پیش‌نیاز |
|---|---|---|---|
| [چشمک‌زن](blink/README.fa.md) | کلاک، رجیستر، شمارنده | مبتدی | ندارد |
| [سلام سریال](uart-hello/README.fa.md) | ارتباط سریال، استفاده از ماژول‌ها | مبتدی | چشمک‌زن |

در راه: گرفتن تصویر از دوربین OV7670.

## چه چیزهایی لازم است؟

- برد و کابل USB
- نرم‌افزار **Xilinx ISE 14.7** (نسخه‌ی رایگان WebPACK کافی است)
- برنامه‌ی **mojo-load** یا **MojoLoader** برای ریختن طرح روی برد، از مخزن [mojo-plus-tools](https://github.com/mhtayebzadeh/mojo-plus-tools)

## روش اول: با محیط ISE

هر پروژه یک پروژه‌ی آماده‌ی ISE در پوشه‌ی `ise` خودش دارد.

۱. در ISE از منوی **File > Open Project** فایل پروژه را باز کنید، مثلاً `blink/ise/blink.xise`

۲. در پنل **Hierarchy** روی هر فایل دو بار کلیک کنید تا برای ویرایش باز شود.

۳. روی ماژول اصلی، مثلاً `blink`، یک بار کلیک کنید تا انتخاب شود.

۴. در پنل **Processes** روی **Generate Programming File** دو بار کلیک کنید.

۵. نتیجه فایل `blink/ise/blink.bit` است. آن را با MojoLoader یا دستور زیر روی برد بریزید:

</div>

```bash
mojo-load --ram blink/ise/blink.bit
```

<div dir="rtl">

در لینوکس می‌توانید ISE را این‌طور باز کنید:

</div>

```bash
bash -c 'source /opt/Xilinx/14.7/ISE_DS/settings64.sh; ise blink/ise/blink.xise'
```

<div dir="rtl">

## روش دوم: با خط فرمان لینوکس

</div>

```bash
./build.sh blink
mojo-load --ram blink/build/blink.bin
```

<div dir="rtl">

دستور اول کد را به فایل قابل اجرا روی FPGA تبدیل می‌کند و دستور دوم آن را روی برد می‌ریزد.

## پوشه‌ها

- پوشه‌ی `common`: ماژول‌های کوچکی که چند پروژه از آن‌ها استفاده می‌کنند
- بقیه‌ی پوشه‌ها: هر کدام یک پروژه

</div>
