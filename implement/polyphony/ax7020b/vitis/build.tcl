set projpath [pwd]
puts "Current workspace is $projpath"
setws $projpath
getws
set xsaName ax7020b
set appName uart

# platform create \
#     -name $xsaName \
#     -hw $projpath/$xsaName.xsa \
#     -proc ps7_cortexa9_0 \
#     -os freertos10_xilinx \
#     -arch 32-bit \
#     -out $projpath

platform create \
    -name $xsaName \
    -hw $projpath/$xsaName.xsa \
    -proc ps7_cortexa9_0 \
    -os standalone \
    -arch 32-bit \
    -out $projpath
platform active $xsaName
repo -add-platforms $xsaName
domain active

app create \
    -name $appName \
    -platform $xsaName \
    -domain standalone_domain \
    -template "Zynq FSBL"
importsources \
    -name $appName \
    -path $projpath/src/$appName
app config -name $appName -add libraries m
bsp setlib -name xilffs -ver 5.0
bsp regenerate

platform generate

append appName "_system"
sysproj build -name $appName