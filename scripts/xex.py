"""XEX2 directory only, without loading the executable."""
import json, struct, sys

def parse(data):
    def u(p):
        return struct.unpack_from('>I',data,p)[0]
    magic,flags,end,_,security,count = struct.unpack_from('>4s5I',data)
    if magic != b'XEX2' or not 24+8*count <= end <= len(data):
        raise ValueError('invalid XEX2 directory')
    fields, libraries = {}, []
    for pos in range(24,24+8*count,8):
        key,v = u(pos),u(pos+4)
        n = key & 255
        size = u(v) if n==255 else n*4
        if n>1 and (v+size>end or size<4):
            raise ValueError('invalid optional header')
        fields[hex(key)] = v
        if key == 0x103ff:
            namesz,num = u(v+4),u(v+8)
            p = v+12+namesz
            if p>v+size: raise ValueError('import table')
            labels=[s for s in data[v+12:p].split(b'\0') if s]
            for _ in range(num):
                length = u(p)
                index,records = struct.unpack_from('>HH',data,p+36)
                if length<40+4*records or p+length>v+size:
                    raise ValueError('import records')
                libraries.append(dict(name=labels[index].decode('ascii','replace') if index<len(labels) else None,
                    name_index=index,id=u(p+24),slots=[hex(u(p+40+i*4)) for i in range(records)]))
                p+=length
    return dict(flags=flags,image_offset=end,security_offset=security,optional=fields,
                entry=fields.get('0x10100'),base=fields.get('0x10201'),
                export_directory_offset=fields.get('0xe10402'),imports=libraries)

if __name__=='__main__':
    with open(sys.argv[1],'rb') as f:
        header=f.read(24)
        size=int.from_bytes(header[8:12],'big')
        if not 24<=size<=16777216: raise ValueError('header size')
        print(json.dumps(parse(header+f.read(size-24)), indent=2))
