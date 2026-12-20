const path=require('node:path');
const assert=require('node:assert/strict');
const {view,flip,driver}=require(path.resolve(process.argv[3],'tests/LayoutDriver.cjs'));
const check=driver(__dirname);
const game=process.argv[2];
for(const [name,draw] of [['CivilizationV.exe',0xdeff0],['CivilizationV_DX11.exe',0xadde0],['CivilizationV_Tablet.exe',0xad530]]){
    const file=path.join(game,name),b=view(file);
    assert.equal(check(b)[0],draw);
    assert.equal(check(view(file,4096))[0],draw+4096);
    assert.equal(check(flip(b,0x1900))[0],draw);
    for(const i of [0xa3,0x10d,0x20e,0x22e,0x355])assert.equal(check(flip(b,draw+i))[0],0);
    const duplicate=Buffer.from(b);b.copy(duplicate,draw+0x1000,draw,draw+0x393);
    assert.equal(check(duplicate)[0],0);
    duplicate[draw]^=1;
    for(const op of [0xc,0x35,0xcc,0xe4,0x166,0x1b8]){
        duplicate.writeInt32LE(b.readInt32LE(draw+op+1)-0x1000,draw+0x1000+op+1);
    }
    assert.equal(check(duplicate)[0],draw+0x1000);
    console.log('PASS',name,'draw, relocation, candidate counts, slot/leader checks, fallback, ambiguity');
}
const file=path.join(game,'Assets/DLC/Expansion2/CvGameCore_Expansion2.dll'),b=view(file);
assert.deepEqual(check(b).slice(1,3),[0x372934,1]);
assert.equal(check(view(file,4096))[1],0x373934);
assert.equal(check(flip(b,0x1900))[1],0x372934);
for(const i of [0x372934+0x1c,0x372934+0x3c,0x37a904+0x1bc,0x372474+8])assert.equal(check(flip(b,i))[1],0);
console.log('PASS GameCore SDK methods, moved tables and incompatible methods');
