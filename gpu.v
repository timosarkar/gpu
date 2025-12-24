module gpu #(parameter WIDTH=256, HEIGHT=256)(
    input wire clk,
    input wire rst,
    input wire [2:0] cmd,       // 000=nop, 001=pixel, 010=rect, 011=line, 100=triangle
    input wire [7:0] x0, y0,
    input wire [7:0] x1, y1,
    input wire [7:0] x2, y2,
    input wire [23:0] color     // 24-bit RGB
);

    // 24-bit RGB framebuffer
    reg [23:0] framebuffer[0:WIDTH*HEIGHT-1];

    // Module-level integers
    integer i, dx, dy, sx, sy, err, e2;
    integer xi, yi;
    integer tmpX, tmpY;
    integer xL, xR, y;
    integer vx0, vx1, vx2, vy0, vy1, vy2;
    reg done;

    always @(posedge clk) begin
        if(rst) begin
            for(i=0;i<WIDTH*HEIGHT;i=i+1)
                framebuffer[i] <= 24'h000000; // black
        end
        else begin
            case(cmd)
                3'b001: begin // pixel
                    if(x0<WIDTH && y0<HEIGHT)
                        framebuffer[y0*WIDTH + x0] <= color;
                end
                3'b010: begin // rectangle 4x4
                    for(dx=0;dx<4;dx=dx+1)
                        for(dy=0;dy<4;dy=dy+1)
                            if(x0+dx<WIDTH && y0+dy<HEIGHT)
                                framebuffer[(y0+dy)*WIDTH + (x0+dx)] <= color;
                end
                3'b011: begin // Bresenham line
                    dx = (x1>x0)? x1-x0 : x0-x1;
                    dy = (y1>y0)? y1-y0 : y0-y1;
                    sx = (x0<x1)? 1 : -1;
                    sy = (y0<y1)? 1 : -1;
                    err = dx - dy;
                    xi = x0; yi = y0;
                    done = 0;
                    while(!done) begin
                        if(xi<WIDTH && yi<HEIGHT)
                            framebuffer[yi*WIDTH + xi] <= color;
                        if(xi==x1 && yi==y1)
                            done = 1;
                        e2 = 2*err;
                        if(!done && e2 > -dy) begin err = err - dy; xi = xi + sx; end
                        if(!done && e2 < dx) begin err = err + dx; yi = yi + sy; end
                    end
                end
                3'b100: begin // filled triangle
                    vx0 = x0; vy0 = y0;
                    vx1 = x1; vy1 = y1;
                    vx2 = x2; vy2 = y2;

                    // sort vertices by y
                    if(vy0>vy1) begin tmpX=vx0; vx0=vx1; vx1=tmpX; tmpY=vy0; vy0=vy1; vy1=tmpY; end
                    if(vy0>vy2) begin tmpX=vx0; vx0=vx2; vx2=tmpX; tmpY=vy0; vy0=vy2; vy2=tmpY; end
                    if(vy1>vy2) begin tmpX=vx1; vx1=vx2; vx2=tmpX; tmpY=vy1; vy1=vy2; vy2=tmpY; end

                    for(y=vy0; y<=vy2; y=y+1) begin
                        if(y<vy1) begin
                            if(vy1-vy0==0) xL=vx0; else xL = vx0 + ((vx1-vx0)*(y-vy0))/(vy1-vy0);
                            if(vy2-vy0==0) xR=vx0; else xR = vx0 + ((vx2-vx0)*(y-vy0))/(vy2-vy0);
                        end else begin
                            if(vy2-vy1==0) xL=vx1; else xL = vx1 + ((vx2-vx1)*(y-vy1))/(vy2-vy1);
                            if(vy2-vy0==0) xR=vx0; else xR = vx0 + ((vx2-vx0)*(y-vy0))/(vy2-vy0);
                        end
                        if(xL>xR) begin tmpX=xL; xL=xR; xR=tmpX; end
                        for(i=xL;i<=xR;i=i+1)
                            if(i<WIDTH && y<HEIGHT)
                                framebuffer[y*WIDTH + i] <= color;
                    end
                end
            endcase
        end
    end
endmodule
