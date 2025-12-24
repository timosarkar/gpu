#include <SDL.h>
#include <fstream>
#include <iostream>
#include <vector>

const int WIDTH = 256;
const int HEIGHT = 256;

int main() {
    if(SDL_Init(SDL_INIT_VIDEO)!=0){
        std::cerr << "SDL_Init Error: " << SDL_GetError() << "\n";
        return 1;
    }

    SDL_Window* win = SDL_CreateWindow("Toy GPU", 100,100, WIDTH*3, HEIGHT*3, SDL_WINDOW_SHOWN);
    SDL_Renderer* ren = SDL_CreateRenderer(win,-1,SDL_RENDERER_ACCELERATED);
    SDL_Texture* tex = SDL_CreateTexture(ren, SDL_PIXELFORMAT_ARGB8888, SDL_TEXTUREACCESS_STREAMING, WIDTH, HEIGHT);

    std::vector<uint8_t> framebuffer24(WIDTH*HEIGHT*3);
    std::vector<uint32_t> framebuffer32(WIDTH*HEIGHT);

    bool running = true;
    SDL_Event e;

    while(running){
        while(SDL_PollEvent(&e)){
            if(e.type == SDL_QUIT) running = false;
        }

        std::ifstream fin("framebuffer.raw", std::ios::binary);
        if(fin){
            fin.read((char*)framebuffer24.data(), WIDTH*HEIGHT*3);
            fin.close();

            for(int i=0;i<WIDTH*HEIGHT;i++){
                uint8_t r = framebuffer24[i*3 + 0];
                uint8_t g = framebuffer24[i*3 + 1];
                uint8_t b = framebuffer24[i*3 + 2];
                framebuffer32[i] = 0xFF000000 | (r<<16) | (g<<8) | b;
            }

            SDL_UpdateTexture(tex, NULL, framebuffer32.data(), WIDTH*sizeof(uint32_t));
        }

        SDL_RenderClear(ren);
        SDL_RenderCopy(ren, tex, NULL, NULL);
        SDL_RenderPresent(ren);

        SDL_Delay(30);
    }

    SDL_DestroyTexture(tex);
    SDL_DestroyRenderer(ren);
    SDL_DestroyWindow(win);
    SDL_Quit();

    return 0;
}
