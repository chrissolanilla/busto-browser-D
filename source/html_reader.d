module html_reader;

import std.string : indexOf;
import std.array : appender;

struct LinkSpan {
    int start;
    int end;
    string url;
}

void eraseBetween(ref string s, string open, string close)
{
    while (true)
    {
        auto a = s.indexOf(open);
        if (a == -1) break;

        auto b = s.indexOf(close, a + open.length);
        if (b == -1)
        {
            s = s[0 .. a];
            break;
        }

        s = s[0 .. a] ~ s[b + close.length .. $];
    }
}

void replaceAll(ref string s, string from, string to)
{
    size_t pos = 0;
    while (true)
    {
        auto i = s.indexOf(from, pos);
        if (i == -1) break;

        s = s[0 .. i] ~ to ~ s[i + from.length .. $];
        pos = i + to.length;
    }
}

string htmlToTextBasic(string input, ref LinkSpan[] links)
{
    string s = input.dup;

    eraseBetween(s, "<script", "</script>");
    eraseBetween(s, "<style",  "</style>");

    string[10] breaks = [
        "<br>", "<br/>", "<br />",
        "<p>", "</p>",
        "</div>",
        "</h1>", "</h2>", "</h3>",
        "</li>"
    ];

    foreach (tag; breaks)
    {
        replaceAll(s, tag, "\n");
    }

    replaceAll(s, "<h1>", "\n# ");
    replaceAll(s, "<h2>", "\n## ");
    replaceAll(s, "<h3>", "\n### ");

    replaceAll(s, "<ul>", "\n");
    replaceAll(s, "<ol>", "\n");
    replaceAll(s, "<li>", "• ");

    links.length = 0;

    {
        auto output = appender!string();
        bool inTag = false;

        foreach (ch; s)
        {
            if (ch == '<')
            {
                inTag = true;
                continue;
            }
            if (ch == '>')
            {
                inTag = false;
                continue;
            }
            if (!inTag)
                output.put(ch);
        }

        s = output.data;
    }

    auto finalOut = appender!string();
    int nlRun = 0;
    foreach (ch; s)
    {
        if (ch == '\r')
            continue;

        if (ch == '\n')
        {
            ++nlRun;
            if (nlRun <= 2)
                finalOut.put('\n');
        }
        else
        {
            nlRun = 0;
            finalOut.put(ch);
        }
    }

    return finalOut.data;
}

