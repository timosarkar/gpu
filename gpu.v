module gpu #(parameter WIDTH=256, HEIGHT=256)(
    input wire clk,
    input wire rst,
    input wire [2:0] cmd,        // 000=nop, 001=pixel, 010=rect, 011=line, 100=triangle, 101=triangle3d
    input wire [7:0] x0, y0, x1, y1, x2, y2,
    input wire signed [15:0] vx0_3d, vy0_3d, vz0_3d,
    input wire signed [15:0] vx1_3d, vy1_3d, vz1_3d,
    input wire signed [15:0] vx2_3d, vy2_3d, vz2_3d,
    input wire [23:0] color
);

    reg [23:0] framebuffer[0:WIDTH*HEIGHT-1];

    integer i, dx, dy, sx, sy, err, e2;
    integer xi, yi;
    integer tmpX, tmpY;
    integer xL, xR, y;
    integer px0, py0, px1, py1, px2, py2;
    integer vx0, vx1, vx2, vy0, vy1, vy2;
    reg done;

    parameter SCALE = 100;
    parameter DIST = 50;

    always @(posedge clk) begin
        if(rst) begin
            for(i=0;i<WIDTH*HEIGHT;i=i+1)
                framebuffer[i] <= 24'h000000;
        end
        else begin
            case(cmd)
                3'b001: if(x0<WIDTH && y0<HEIGHT) framebuffer[y0*WIDTH + x0] <= color;
                3'b010: for(dx=0;dx<4;dx=dx+1) for(dy=0;dy<4;dy=dy+1) if(x0+dx<WIDTH && y0+dy<HEIGHT) framebuffer[(y0+dy)*WIDTH + (x0+dx)] <= color;
                3'b011: begin
                    dx = (x1>x0)? x1-x0 : x0-x1;
                    dy = (y1>y0)? y1-y0 : y0-y1;
                    sx = (x0<x1)? 1 : -1;
                    sy = (y0<y1)? 1 : -1;
                    err = dx - dy;
                    xi = x0; yi = y0;
                    done = 0;
                    while(!done) begin
                        if(xi<WIDTH && yi<HEIGHT) framebuffer[yi*WIDTH + xi] <= color;
                        if(xi==x1 && yi==y1) done=1;
                        e2 = 2*err;
                        if(!done && e2 > -dy) begin err=err-dy; xi=xi+sx; end
                        if(!done && e2 < dx) begin err=err+dx; yi=yi+sy; end
                    end
                end
                3'b100: begin
                    vx0=x0; vy0=y0; vx1=x1; vy1=y1; vx2=x2; vy2=y2;
                    // 2D triangle rasterization (same as before)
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
                            if(i<WIDTH && y<HEIGHT) framebuffer[y*WIDTH + i] <= color;
                    end
                end
                3'b101: begin
                    // Project 3D vertices
                    px0 = WIDTH/2 + (vx0_3d*SCALE)/(vz0_3d + DIST);
                    py0 = HEIGHT/2 - (vy0_3d*SCALE)/(vz0_3d + DIST);
                    px1 = WIDTH/2 + (vx1_3d*SCALE)/(vz1_3d + DIST);
                    py1 = HEIGHT/2 - (vy1_3d*SCALE)/(vz1_3d + DIST);
                    px2 = WIDTH/2 + (vx2_3d*SCALE)/(vz2_3d + DIST);
                    py2 = HEIGHT/2 - (vy2_3d*SCALE)/(vz2_3d + DIST);

                    // Rasterize as 2D triangle
                    vx0 = px0; vy0 = py0; vx1 = px1; vy1 = py1; vx2 = px2; vy2 = py2;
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
                            if(i<WIDTH && y<HEIGHT) framebuffer[y*WIDTH + i] <= color;
                    end
                end
            endcase
        end
    end
endmodule
