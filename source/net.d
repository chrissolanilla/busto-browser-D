module net;

import std.net.curl : HTTP;
import std.conv : to;

struct HttpResult {
    bool   ok;
    long   status;
    string body;
    string err;
}

HttpResult httpGet(string url)
{
    HttpResult r;

    auto client = HTTP(url);
    string buffer;

    client.onReceive = (ubyte[] data)
    {
        buffer ~= to!string(data);
        return data.length;
    };

    try
    {
        client.perform();

        r.status = client.statusLine.code;
        r.body   = buffer;
        r.ok     = (r.status >= 200 && r.status < 300);

        if (!r.ok)
            r.err = "HTTP " ~ to!string(r.status);
    }
    catch (Exception e)
    {
        r.ok   = false;
        r.err  = e.msg;
        r.body = "";
        r.status = 0;
    }

    return r;
}

