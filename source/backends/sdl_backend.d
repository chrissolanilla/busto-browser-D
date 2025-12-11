module backends.sdl_backend;

import std.stdio;
import std.string;
import std.conv;
import std.exception;
import bindbc.sdl;

import net: httpGet, HttpResult;
import html_reader : htmlToTextBasic, LinkSpan;

void runWithSdl()
{
    //load sdl
    auto support = loadSDL();
    if (support == SDLSupport.noLibrary)
        throw new Exception("SDL2 library not found (install libSDL2 / sdl2).");
    if (support == SDLSupport.badLibrary)
        throw new Exception("SDL2 library found but too old / wrong version.");

    scope(exit) unloadSDL();

    //init video
    if (SDL_Init(SDL_INIT_VIDEO) != 0)
	{
		auto msg = "SDL_Init failed: " ~ fromStringz(SDL_GetError());
		throw new Exception(msg.idup);
	}

    scope(exit) SDL_Quit();

    const int width  = 1280;
    const int height = 720;

    SDL_Window* window = SDL_CreateWindow(
        "Busto Browser (D + SDL)".ptr,
        SDL_WINDOWPOS_CENTERED,
        SDL_WINDOWPOS_CENTERED,
        width,
        height,
        SDL_WINDOW_RESIZABLE | SDL_WINDOW_SHOWN
    );

    if (window is null)
	{
		auto msg = "SDL_CreateWindow failed: " ~ fromStringz(SDL_GetError());
		throw new Exception(msg.idup);
	}

    scope(exit) SDL_DestroyWindow(window);

    //2d rendering rn, no vulkan or opengl
    SDL_Renderer* renderer = SDL_CreateRenderer(
        window,
        -1,
        SDL_RENDERER_ACCELERATED | SDL_RENDERER_PRESENTVSYNC
    );
    if (renderer is null)
	{
		auto msg = "SDL_CreateRenderer failed: " ~ fromStringz(SDL_GetError());
		throw new Exception(msg.idup);
	}

    scope(exit) SDL_DestroyRenderer(renderer);

    bool running = true;
    SDL_Event event;
	//simple browser state
    string url    = "https://example.com";
    string status = "Type URL and press Enter";
    string page   = "";
    bool   loading = false;

    //enable text input events
    SDL_StartTextInput();
    scope(exit) SDL_StopTextInput();



	LinkSpan[] links;
	while (running)
    {
        //event loop
        while (SDL_PollEvent(&event) != 0)
        {
            switch (event.type)
            {
                case SDL_QUIT:
                    running = false;
                    break;

                case SDL_KEYDOWN:
                    //special keys (backspace, return, esc)
                    switch (event.key.keysym.sym)
                    {
                        case SDLK_ESCAPE:
                            running = false;
                            break;

                        case SDLK_BACKSPACE:
                            if (!url.empty)
                                url = url[0 .. $-1];
                            break;

                        case SDLK_RETURN:
                            //trigger HTTP fetch synchronously for now
                            if (!loading && url.length > 0)
                            {
                                loading = true;
                                status  = "Loading " ~ url ~ "...";
                                writeln("Fetching: ", url);

                                auto res = httpGet(url);
                                page     = res.body;
                                if (res.ok)
								{
									page = htmlToTextBasic(page, links);
									status = "OK " ~ to!string(res.status);
								}
                                else
                                    status = "Error: " ~ (res.err.length ? res.err : "unknown");

                                //for now, just dump body to terminal so you can see it works
                                writeln("----- RESPONSE BEGIN -----");
                                writeln(page);
                                writeln("----- RESPONSE END -----");

                                loading = false;
                            }
                            break;

                        default:
                            break;
                    }
                    break;

                case SDL_TEXTINPUT:
                    //normal text input (letters, numbers, etc.)
                    //event.text.text is a C char[32]
                    auto text = fromStringz(event.text.text.ptr);
                    url ~= text;
                    break;

                default:
                    break;
            }
        }

        //render frame (still just a blank color for now)
		//dark bg
        SDL_SetRenderDrawColor(renderer, 20, 30, 40, 255);
        SDL_RenderClear(renderer);

        SDL_RenderPresent(renderer);
    }

    writeln("SDL backend shutting down.");
}

