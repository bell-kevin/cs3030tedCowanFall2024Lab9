<a name="readme-top"></a>

# Lab 9: PowerShell Filemaker

Introduction

Lab 9 is a translation of Lab 6. Your filemaker.ps1 script is to create a file containing a specified number of records based on a record layout. The record layout consists of constants and verbs that when read and executed by your PowerShell script, will cause a file to be created that matches that format.

Most of the details of this lab are covered in Lab 6, so keep the Lab 6 writeup handy as you work through this assignment. This writeup provides the details specific to PowerShell and a summary of the details from Lab 6. This lab might be most quickly completed by copying over your Lab 6 Python code and translating it into PowerShell.
Requirements

Your PowerShell script shall be named filemaker.ps1, found in the root folder of your private rep and be marked executable.

Usage: ./filemaker.ps1 INPUTCOMMANDFILE OUTPUTFILE RECORDCOUNT

The INPUTCOMMANDFILE contains one command per line in the file. Your filemaker script shall support the following commands in the INPUTCOMMANDFILE:
HEADER "string" 	

writes "string" once at the top of the file
STRING "string" or STRING 'string' 	

writes the constant "string" to each record in the output. Strings can be enclosed in single or double quote marks.
WORD label "filename" 	

write a random word from file "filename"
INTEGER label min max 	

write a random integer between min and max inclusive
REFER label 	

write the item referred to by LABEL (see notes below)

The label identifier you see above is a string that is unique in this file from all other labels and is a way to reference something created earlier. For example, consider the following sample command file we will call lab9cmds:
COMMAND 	EXPLANATION

STRING '"'
	

Output a double quote (notice that it is a single quote followed by a double quote followed by a single quote)

WORD lastname "surnames.txt"
	

Output a random word from file "surnames.txt", labeled lastname

STRING ", "
	

Output a comma followed by a space

WORD firstname "firstnames.txt"
	

Output a random word from file "firstnames.txt", labeled firstname

STRING '","'
	

Output a double quote, comma and a double qoute

REFER firstname
	

Output the same random word in this record as the command labeled firstname

STRING "."
	

Output a period

REFER lastname
	

Output the same random word in this record as the command labeled lastname

STRING '@mail.weber.edu"\n'
	

Output @mail.weber.edu followed by a double quote and a newline

If all input files were available and you were to execute this command:

./filemaker commandfile1 outputfile.txt 3

Your script should produce a file called outputfile with three lines in it, with content similar to this:

"Cowan, Ted","Ted.Cowan@mail.weber.edu"
"Mouse, Mickey","Mickey.Mouse@mail.weber.edu"
"Duck, Donald","Donald.Duck@mail.weber.edu"

Helpful Hints
Suggested logic:

    Check for errors

        Issue an Usage message and exit(1) if the user did not specify all three parameters

        Convert RECORDCOUNT from a string to an integer (call it $recordCount) and exit(1) if not numeric or not a positive integer.

        Issue an appropriate Error message and exit(1) if an error occurs opening any of the files.

    Preprocess headers and files: Do this only once. For each line in the commandfile:

        HEADER: write the header string to the output file

        For WORD commands, "slurp" the entire file as a single list into a dictionary called $randomFiles, using Get-Content. Use the name of the file as the key. exit (1) if the file is not readable.

    Do the following steps for each record to be created:

        Initialize in dictionary $randomData

        Generate random data and populate dictionary $randomData using random INTEGER generators and file data in dictionary randomFiles

        Generate output from commands and dictionary $randomData

PowerShell Hints

PowerShell has no direct equivalent to shlex, so we will use regular expressions to match the command name and extract the parameters of the command. As in Lab 6, do not attempt to extract the parameters with split(" "): quoted strings can contain imbedded spaces.

Verify the commandline

    The built-in PowerShell variable $args is an array containing the commandline arguments typed by the user. If there are not 3 commandline parameters, issue a "Usage:" message and exit 1.

if ($args.length -ne 3) {
    write-host ("Usage: ./filemaker.ps1 <commandfile> <outputfile> <recordcount>")
    exit 1
}

Reading a file

    Use Get-Content to read the input file and "slurp" the entire file into an array. Put it inside a try/catch. The -erroraction stop operand permits the catch block to execute if the open fails.

try {
    $inputCommands = Get-Content -path $args[0] -erroraction stop 
}
catch {
    write-host ("Error opening or reading command file: $($_)") 
    exit 1
}

	Read the entire file named by $args[0] into array $inputCommands
	Output an error message if 'Get-Content' fails. $_ is the system-generated error message, and $($_) inserts $_ into the string for display.

Creating a new file

    Use New-Item to open your output file

try {
    $outputFile = $args[1]
    New-Item -path $outputFile -erroraction stop | out-null 
}
catch {
    write-host ("Error opening output file: $($_)") 
    exit 1
}

	piping the output of New-Item to out-null gets rid of unnecessary messages from appearing on the terminal.
	Output an error message if New-Item fails, with the system-generated output message.

Writing to an output file

        Use Add-Content to write a string to a file

        Translate the \t and \n characters to their PowerShell equivalents `t (backtick t) and `n (backtick n)

        Prevent a newline from being automatically appended to the string being written

        In the example below, I created a function called writeToFile() to perform the translations so I wouldn’t have to do it everywhere in my script I needed to output a string.

function writeToFile ($outputFile, $outputString) { 
    $outputString = $outputString -replace [regex]::escape("\t"), "`t" 
    $outputString = $outputString -replace [regex]::escape("\n"), "`n" 
    try {
        add-content -path $outputFile -value $outputString -nonewline 
    }
    catch {
        write-host "Write failed to file $($outputFile): $_"
        exit 1
    }
}

	$outputFile is the name of the outputfile as provided on the commandline. $outputString is the string to be written.
	Translating tabs to the PowerShell equivalent
	Translating newlines to the PowerShell equivalent
	Preventing an automatic newline with the -nonewline option

Using Random Numbers

        Use Get-Random to obtain a random item from an array variable or to generate a random integer.

$randomWord = Get-Random -inputobject $arrayVariable { 
$randomInteger = Get-Random -min $integerMin -max $integerMax 
}

	Store in $randomWord a randomly retrieved entry from array $arrayVariable.
	Store in $randomInteger a randomly generated integer between $integerMin and $integerMax.
	In the examples below, $command is a line read from the commandfile. In the regular expressions, \w matches alphanumeric characters, "\s" matches whitespace, "^" matches the beginning of the string and "$" at the end matches the end of the string.

Matching HEADER

        Match the HEADER command followed by a string in "double quotes".

if ($command -match '^HEADER\s+"(.*)"$') { 
	writeToFile $outputFile $matches.1 
}

	Search the $command variable for “HEADER” followed by whitespace followed by something in double-quote marks.
	Write the string inside the double quote marks out to the output file by calling my convenient function I wrote called writeToFile().

Matching STRING

    Match the STRING command like you would match HEADER. However, you must use two regular expressions, one to match strings in "double quotes", the other for matching strings in 'single quotes'.

if ($command -match '^STRING\s+"(.*)"$' -or $command -match "^STRING\s+'(.*)'$" ) { 
	$stringValue = $matches.1 
}

	Match STRING followed by a string in "double quotes" OR match STRING followed by a string in 'single quotes'.
	Save the string to variable $stringValue

Matching WORD

    Match the WORD command and extract the label and the filename with a regular expression. In this lab, the filename will use only double-quotes as delimiters.

if ($command -match '^WORD\s+(.*)\s+"(.*)"$') { 
	$WORDLabel = $matches.1 
	$WORDFilename = $matches.2 
}

	Search the $command variable for “WORD” followed by whitespace followed by a string of non-blank characters (the label) followed by something in double-quote marks (the file name), using a regular expression.
	Save the label to variable $WORDLabel
	Save the filename to variable $WORDFilename

Matching INTEGER

    Match the INTEGER command and extract the label, min and max with a regular expression.

if ($command -match '^INTEGER\s+(\w+)\s+(\d+)\s+(\d+)$') { 
	$integerLabel = $matches.1 
	$integerMin = $($matches.2).toInt32($null) 
	$integerMax = $($matches.3).toInt32($null) 
}

	Search the $command variable for “INTEGER” followed by whitespace followed by a string of word characters (label) followed by a string of digits (min) followed by a string of digits (max) using a regular expression.
	Save the label to variable $integerLabel
	convert the min string to an integer and save it to variable $integerMin
	convert the max string to an integer and save it to variable $integerMin

Matching REFER

    Match the REFER command and extract the label using a regular expression.

if ($command -match '^REFER\s+(\w+)$' ) { 
	$referLabel = $matches.1 
}

	Search the $command variable for “INTEGER” followed by whitespace followed by a string of word characters (label) using a regular expression.
	Save the label to variable $referLabel
Clone your private repo on github.com

In the assignment module in Canvas, find the link to the Canvas page entitled "Clone your Lab 9 Repo", click on it and follow the instructions.
Copy your private repo down to your Linux system

 git clone https://github.com/cowancs3030<SEMESTER>/lab9-YOURGITHUBUSERNAME

 cd lab9-YOURGITHUBUSERNAME

Write and test filemaker.ps1

Fire up your favorite text editor, and update the header for filemaker.ps1:

#!/usr/bin/env pwsh
# (Your name)
# Lab 9 - PowerShell Filemaker
# CS 3030 - Scripting Languages

(add your jaw-dropping code here)

Test files provided for your convenience

When manually testing your script, the following files are available in your repo for you to use in testing.
firstnames.txt 	

a file of first names, one per line
surnames.txt 	

a file of surnames (last names), one per line
lab9cmds 	

the command file used in the example above
lab9cmds2 	

the command file above plus HEADER and INTEGER

As mentioned many times before, manually run your code to make sure it produces the proper output and does not crash or loop forever. After verifying your code meets the requirements, run cucumber to verify:

cucumber

	cucumber randomly generates testfiles so you will want to run cucumber many, many times to verify your script’s operation.
Submit your assignment code for grading
	Remember, you must push your script in your private repo to github.com to receive any points, for all assignments in this course.

git add filemaker.ps1
git commit -m"COMMIT MESSAGE"
git push origin master

For this lab you will have created the following executable files, in the root folder of your repo:

filemaker.ps1

Grading

Here is how you earn points for this assignment:
FEATURES 	POINTS

Must-Have Features

Script is named filemaker.ps1 and found in its proper place in your private repo (the root folder)
	

5

Script is executable
	

5

Required Features

Script prints a “Usage:” statement and exits rc=1 if any of the commandline parameters are missing
	

10

Script prints an error message containing the word “Error” and exits rc=1 if the INPUTCOMMANDFILE file cannot be opened
	

10

Script prints an error message containing the word “Error” and exits rc=1 if the OUTPUTFILE file cannot be opened
	

10

Script prints an error message containing the word “Error” and exits rc=1 if the COUNT is negative or not a number
	

10

Script exits rc=0 on successful completion
	

10

Script outputs the requested number of records
	

30

Script supports HEADER
	

30

Script supports STRING
	

40

Script supports WORD
	

20

Script supports WORD with true randomness
	

20

Script supports INTEGER
	

20

Script supports INTEGER with true randomness
	

20

Script supports REFER to a label on a WORD command
	

30

Script supports REFER to a label on a INTEGER command
	

30

Grand Total
	

300


--------------------------------------------------------------------------------------------------------------------------
== We're Using GitHub Under Protest ==

This project is currently hosted on GitHub.  This is not ideal; GitHub is a
proprietary, trade-secret system that is not Free and Open Souce Software
(FOSS).  We are deeply concerned about using a proprietary system like GitHub
to develop our FOSS project. I have a [website](https://bellKevin.me) where the
project contributors are actively discussing how we can move away from GitHub
in the long term.  We urge you to read about the [Give up GitHub](https://GiveUpGitHub.org) campaign 
from [the Software Freedom Conservancy](https://sfconservancy.org) to understand some of the reasons why GitHub is not 
a good place to host FOSS projects.

If you are a contributor who personally has already quit using GitHub, please
email me at **bellKevin@pm.me** for how to send us contributions without
using GitHub directly.

Any use of this project's code by GitHub Copilot, past or present, is done
without our permission.  We do not consent to GitHub's use of this project's
code in Copilot.

![Logo of the GiveUpGitHub campaign](https://sfconservancy.org/img/GiveUpGitHub.png)

<p align="right">(<a href="#readme-top">back to top</a>)</p>
