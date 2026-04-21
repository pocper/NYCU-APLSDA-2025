# NYCU-APLSDA-2025
## 簡介
- **學校** : 國立陽明交通大學
- **開課單位** : 電控碩
- **課程名稱** : 進階可程式邏輯系統設計與應用
- **授課教授** : 歐陽盟 教授
- **修課時間** : 2025年02月~2025年06月
- **最終成績** : A


## 成果展示 (Screenshots)
<table table-layout="fixed" width="100%">
  <tr>
    <td align="center" width="50%">
      <a href="https://www.youtube.com/shorts/RJ38siD3Uvs" target="_blank">
        <img src="https://img.youtube.com/vi/RJ38siD3Uvs/hqdefault.jpg" alt="Watch Video - Lab10 part4" width="100%" style="max-width:400px;"/>
      </a>
      <p><b>Lab10 part4</b><br>SW[0]可以決定影片是否水平翻轉，SW[1]可以決定影片是否垂直翻轉</p>
    </td>
    <td align="center" width="50%">
      <a href="https://www.youtube.com/shorts/y40Se3knPLo" target="_blank">
        <img src="https://img.youtube.com/vi/y40Se3knPLo/hqdefault.jpg" alt="Watch Video - 期末專題 part2" width="100%" style="max-width:400px;"/>
      </a>
      <p><b>期末專題 part2</b><br>畫中畫，顯示即時影像及動態圖片</p>
    </td>
  </tr>
</table>

## 開發環境與工具 (Development Environment & Tools)
1. Terasic DE1-SoC Board
   - Cyclone-V-SoC 5CSEMA5F31 (FPGA + Dual-Core ARM Cortex-A9)
2. Terasic TRDB-D5M (lab10 / Final Project)
   - 500萬像素數位相機
3. Quartus Prime

## Lab內容
1. Lab01 - Switches, Light, and Multiplexers
   - 實驗目的：透過開關決定輸入數值，並將結果呈現在七段顯示器上
   - 實驗結果： Sum = A + B + Cin
   - 輸入/輸出:
        ``` txt
        // Input
        A = SW[7:4]
        B = SW[3:0]
        Cin = SW[8]

        // Output
        HEX[5:4] = Sum
        HEX[3:2] = A
        HEX[1:0] = B
        LEDR[9] = overflow input of A or overflow input of B
        ```

2. Lab02 - Counters
   - 實驗目的：透過開關設定時鐘，並能正常顯示時間
   - 輸入/輸出:
        ``` txt
        // Input
        SW[9] = Select hour or minute(1:hr, 0:min)
        SW[8] = select time(positive edge trigger)
        SW[7:0] = value of setting time

        // Output
        HEX[5:4] = Hour(0~23)
        HEX[3:2] = Minute (0~59)
        HEX[1:0] = Second (0~59)
        ```

3. Lab03 - Adders, Subtractors, and Multipliers
   - 實驗目的：運用參數化硬體(parameterized modules, LPM)來完成累加運算(Multiply-Accumulate, MAC)
   - 實驗結果：Sum = (A x B) + (C x D)
   - 輸入/輸出：
        ``` txt
        // Input
        KEY[0] = Active-low reset
        KEY[1] = Clock
        KEY[2] = Select (A or C) or (B or D) (1:A/C, 0:B/D)
        KEY[3] = Change display A/B/C/D or S (1:A/B/C/D, 0:S)
        SW[9] = Write Enable
        SW[8] = Select AB or CD (0:AB, 1:CD)
        SW[7:0] = The value of input

        // Output
        LEDR[9] = Carry out
        HEX[3:2] = A or C
        HEX[1:0] = B or D
        ```
4. Lab04 - Finite State Machines
   - 實驗目的：根據狀態(State)來決定counter要如何改變
   - 狀態機：
        | 輸入訊號 (SW[2:1]) |  計數器行為 (Next State) |
        | :---: |  :---: |
        | 2'b00 | counter |
        | 2'b01 | counter + 1 |
        | 2'b10 | counter + 2 |
        | 2'b11 | counter - 1 |

   - 輸入/輸出：
        ``` txt
        // Input
        SW[2] = Input(w1)
        SW[1] = Input(w0)
        SW[0] = Active-low reset
        KEY[0] = clock (negative edge)

        // Output
        HEX[0] = Count (0~9)
        ```

5. Lab05 - Memory Blocks
   - 實驗目的：學習如何操作隨機存取記憶體(Random-Access Memory, RAM)
   - 實驗結果：根據地址及輸入資料決定寫進32 words, each word 8-bits RAM對應的位置
   - 輸入/輸出：
        ``` txt
        // Input
        CLOCK_50 = clock
        SW[4:0] = 5-bits write address
        SW[7:0] = 8-bits write data
        SW[9] = Write Enable

        // Output
        LEDR[0] = Write Signal
        HEX[3:2] = 5-bits address display
        HEX[1:0] = 8-bits read out data
        ```

6. Lab06 - A Simple Processor
   - 實驗目的：CPU 指令(Instruction Set Architecture, ISA)
   - Instruction：
        |Operation|Function performed|
        |---|---|
        |mv Rx, Ry| move Ry is loaded into Rx |
        |mvi Rx, #D| move immediate D is loaded into Rx |
        |add Rx, Ry| Rx = Rx + Ry |
        |sub Rx, Ry| Rx = Rx - Ry |
   - 硬體架構：
        ``` txt
                 +-----------+        +----------+        +-----------+
                 |  Counter  | addr(n)|  Memory  | data(8)| Processor |
                 |           +===/===>+  (32x8)  +===/===>+           |      8
                 |    |>   R |        |    |>    |        |    |>   R |  Bus +--/-->
                 +----*----*-+        +----*-----+        +----*----*-+
                      |    |               |                   |    |
                      |    |               |                   |    |
        MClock -------*----|---------------*                   |    |
                           |                                   |    |
        PClock ------------|-----------------------------------*    |
                           |                                        |
        Resetn ------------*----------------------------------------*
        ```
   - 實驗結果：根據Memory當中的instruction，processor可以正確地執行指令
   - 輸入/輸出：
        ``` txt
        // Input
        KEY[0] = Reset_n
        KEY[1] = Memory Clock
        KEY[2] = Processor Clock
        // Output
        LEDR[7:0] = procerssor bus wires
        HEX[5:4] = DIN
        HEX[3:2] = Value of R0
        HEX[1:0] = Value of R1
        ```

7. Lab07 - ARM and HPS
   - 實驗目的：在ARM系統中的linux執行"Hello World"的程式，並透過USB隨身碟或SD卡執行

8. Lab08 - HPS FPGA and Custom QSYS Component
   - 實驗目的：在ARM系統中透過Qsys操控FPGA的SEG7_LUT

9.  Lab09 - ARM DDR3 Memory
    - 實驗目的：在ARM系統中操控DDR3 Memory，並將Memory數值讀出顯示在七段顯示器上

10. Lab10 - VGA output through DDR3 SDRAM frame buffer
    - 實驗目的：將圖片儲存在DDR3 SDRAM當中，讀出圖片並透過VGA顯示在螢幕
    - 實驗結果：
      - part 2：顯示交通大學的校徽(640x480)
      - part 3：顯示交通大學的校徽(640x480)，並透過SW[0]新增水平線
      - part 4：使用DDR3 SDRAM來當作frame buffer，並透過SW[1:0]來翻轉圖片
        |SW[1:0]|畫面|
        |--|--|
        |0|正常|
        |1|水平翻轉|
        |2|垂直翻轉|
        |3|水平+垂直翻轉|
11. Final Project - Real-time Image Processing
    - 實驗目的：學習如何使用D5M鏡頭
    - 實驗結果：
        - part 1：透過Terasic D5M鏡頭，透過VGA顯示結果在螢幕中
        - part 2：透過Terasic D5M鏡頭，透過VGA顯示結果在螢幕中，並在畫面中加入圖片（Picture-in-Picture, PiP）
        - Part 3：延續part 1，加入實時影像物件辨識功能(一定要透過ARM)，並且要框選至少三種不同的物體