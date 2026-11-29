// HelloWorld.cs - Lab 11 (Configuration and Deployment Tools)
// Author: Lynn Sahyouni
//
// Build (uses the C# compiler that ships with Windows / .NET Framework 4.x):
//   csc.exe /nologo /target:exe /platform:x64 /out:HelloWorld_Lynn_Sahyouni.exe HelloWorld.cs

using System;
using System.Reflection;

[assembly: AssemblyTitle("HelloWorld Lynn Sahyouni")]
[assembly: AssemblyDescription("Lab 11 Hello World console application")]
[assembly: AssemblyCompany("Lynn Sahyouni")]
[assembly: AssemblyProduct("HelloWorld Lynn Sahyouni")]
[assembly: AssemblyCopyright("Copyright (c) 2026 Lynn Sahyouni")]
[assembly: AssemblyVersion("1.0.0.0")]
[assembly: AssemblyFileVersion("1.0.0.0")]

namespace HelloWorldLynnSahyouni
{
    internal static class Program
    {
        private static int Main()
        {
            Console.WriteLine("Hello, World from Lynn_Sahyouni!");
            return 0;
        }
    }
}
