.PHONY: all clean

# Executables
VVP_EXEC = testbench
SDL_EXEC = render

# Verilog sources
VERILOG_SRCS = testbench.v gpu.v

# C++ sources
CPP_SRCS = render.cpp

all: $(VVP_EXEC) $(SDL_EXEC)

# Compile and run Verilog
$(VVP_EXEC): $(VERILOG_SRCS)
	iverilog -o $(VVP_EXEC) $(VERILOG_SRCS)
	vvp $(VVP_EXEC)

# Compile SDL2 viewer
$(SDL_EXEC): $(CPP_SRCS)
	g++ $(CPP_SRCS) -o $(SDL_EXEC) $(shell sdl2-config --cflags --libs)

clean:
	rm -f $(VVP_EXEC) $(SDL_EXEC) framebuffer.raw
