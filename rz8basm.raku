#!/usr/bin/env raku

grammar B8 {
    token TOP       { [ \h* <element> [ \h* <comment>?] \h* ]* %% \n+ }
    token element   { <comment> || <label> || <statement>             }
    token comment   { ';' <( \N* )>                                   }
    token label     { <( <alnum>+ )> ':'                              }
    token statement { $<op>=[<alpha>+] [ \h+ $<arg>=['#'? <alnum>+]]* }
}

class B8-Action {
    enum Reg <A B C BP SP PC FLAGS>;
    enum Ins <nop add sub push pushl pop jmp jmpz jmpnz cmp brk>;

    has      %.labels;
    has      $.pc = 0;
    has      @.ops;
    has Bool $.verbose;

    method label($/) { 
        %!labels{$/.Str} = $!pc; 
    }

    method statement($/) {
        @!ops.push: { op => $<op>.Str, args => $<arg>>>.Str };
        $!pc += 2;
    }

    method TOP($/) {
        my buf8 $bin .= new;
        
        for @!ops -> $stmt {
            my $op  = Ins::{$stmt<op>};
            my @a   = $stmt<args>.map: { .starts-with('#') ?? %!labels{.substr(1)} !! $_ };
            my $r1  = Reg::{@a[0] // ''};
            my $arg = $r1.defined 
                ?? (@a == 2 ?? ($r1 +< 4) +| Reg::{@a[1]} !! $r1) 
                !! (@a[0] // 0).Int;

            printf "0x%02x 0x%02x %s %s\n", $op, $arg, $stmt<op>, $stmt<args>.join(' ') if $!verbose;
            $bin.append($op, $arg);
        }
        
        make $bin;
    }
}

sub MAIN(
    $file,                  #= b8 file
    Bool :v(:$verbose),     #= verbose mode
) {
    my $output = try { B8.parse($file.IO.slurp, actions => B8-Action.new(:$verbose)).made } // die "error: not a valid file";
    'a.out'.IO.spurt($output);
}
