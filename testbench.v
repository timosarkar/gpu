`timescale 1ns/1ps
module testbench;

    reg clk = 0;
    reg rst = 1;
    reg [2:0] cmd;
    reg [7:0] x0, y0, x1, y1, x2, y2;
    reg [23:0] color;

    gpu uut (
        .clk(clk),
        .rst(rst),
        .cmd(cmd),
        .x0(x0), .y0(y0),
        .x1(x1), .y1(y1),
        .x2(x2), .y2(y2),
        .color(color)
    );

    always #5 clk = ~clk;

    initial begin
        #20 rst = 0;
        #10;

        // Draw primitives
// Large pixel in bottom-left (4x4 rectangle)
cmd = 3'b010;     // rectangle command
x0 = 5;           // near left edge
y0 = 250;         // near bottom edge
color = 24'hFF0000; // red
#10;

// Rectangle near bottom-right
cmd=3'b010; x0=200; y0=200; color=24'h00FF00; #10;

// Diagonal line across screen
cmd=3'b011; x0=0; y0=0; x1=255; y1=255; color=24'h0000FF; #10;

// Large triangle
cmd = 3'b100; 
x0 = 210; y0 = 5;    // top vertex
x1 = 250; y1 = 5;    // top-right vertex
x2 = 230; y2 = 40;   // bottom vertex
color = 24'hFF00FF;  // magenta
#10;


        #100;
        export_framebuffer();
        $finish;
    end

    // Export framebuffer as 24-bit RGB
    task export_framebuffer;
        integer fd,i;
        begin
            fd = $fopen("framebuffer.raw","wb");
            for(i=0;i<256*256;i=i+1) begin
                $fwrite(fd, "%c", uut.framebuffer[i][23:16]); // R
                $fwrite(fd, "%c", uut.framebuffer[i][15:8]);  // G
                $fwrite(fd, "%c", uut.framebuffer[i][7:0]);   // B
            end
            $fclose(fd);
            $display("Framebuffer exported!");
        end
    endtask

endmodule
