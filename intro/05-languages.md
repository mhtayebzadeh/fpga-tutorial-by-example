**English** | [فارسی](05-languages.fa.md)

# The languages, and why we use Verilog

The last page before we build something.

## These are not programming languages

C tells a processor what to do, step by step. The languages on this page **describe a circuit**: which parts there are and how they are connected. They are called **HDL**, Hardware Description Languages.

The code can look like C, but it does not run line by line. All its parts work at the same time.

## The main languages

| Language | In short |
|---|---|
| **Verilog** | short, looks a little like C. First made in the 1980s |
| **VHDL** | longer and more strict, so it catches some mistakes early. Also from the 1980s, common in Europe, space and defense |
| **SystemVerilog** | the newer, bigger Verilog. Very common in companies, above all for testing chips |

There are also newer ways:

- **From C or C++ (HLS):** a tool turns a function into a circuit. Useful for heavy math, but you still need to understand the circuit to get a good one.
- **From Python or Scala:** tools like Amaranth and Chisel. At the end most of them write Verilog for you.
- **Drawing:** some programs, ISE too, let you draw the circuit. It is fine for a few parts, but hard to manage when the design grows.

## The same circuit in two languages

This is the heart of our Blink, a counter. Do not worry about the details, just compare the look.

Verilog:

```verilog
always @(posedge clk) begin
    if (rst_n == 0)
        counter <= 0;
    else
        counter <= counter + 1;
end
```

VHDL:

```vhdl
process (clk)
begin
    if rising_edge(clk) then
        if rst_n = '0' then
            counter <= (others => '0');
        else
            counter <= counter + 1;
        end if;
    end if;
end process;
```

We gave both versions to ISE. The result after Synthesize was the same size:

| | Registers | Logic tables |
|---|---|---|
| Verilog | 32 | 33 |
| VHDL | 32 | 33 |

(The Blink page says 32 tables: a later step, Map, saves one.)

So **the language does not make the circuit better or faster**. Your idea of the circuit does.

## Why Verilog here?

1. **It is short.** Less to type and less to read when you are new.
2. **It looks familiar** if you know C. But be careful: it only looks like C.
3. **Our tool knows it.** ISE understands Verilog and VHDL, but not SystemVerilog. We tried: it stops at the first new word, `logic`.
4. **It works everywhere.** Every FPGA company and the free tools, like Icarus Verilog and Yosys, support it.
5. **There are many examples** to learn from.
6. **The next step is easy.** Almost everything you learn is also right in SystemVerilog.

VHDL is a good choice too. If your company or university uses it, learn it: the way of thinking is the same, and one project can even mix both.

## Sources

- Our own test with ISE 14.7
- [Verilog](https://en.wikipedia.org/wiki/Verilog), [VHDL](https://en.wikipedia.org/wiki/VHDL) and [SystemVerilog](https://en.wikipedia.org/wiki/SystemVerilog) on Wikipedia

Next: [Blink](../blink/), our first circuit. If you want to know the board first, read [the board and the chip](../board/).
