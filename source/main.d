module main;

import std.stdio;
import app;

int main(string[] args)
{
    try
    {
        runApp(args);
        return 0;
    }
    catch (Throwable t)
    {
        //throwable catches Exception + Error (like std::exception)
        stderr.writeln("Fatal: ", t.msg);
        return 1;
    }
}

