# What stands in every security room: a wall of screens that shows one network of cameras (Cctv.NETS), and a desk with the
# computer that has the app for them. For the scripts that exec rooms.py; x is the middle of both.
def watching(x,net,computer):
    desk=[('guard_desk',x-69)]
    if has('desktop_pc'): desk+=[('thing',x-1,{'name':'Computer','script':'desktop_pc','y':236,'own_look':False,'screen_size':V(36,26),'installed':Raw(f'PackedStringArray("{net}")'),**computer})]
    return [('thing',x,{'name':'Screens','script':'camera_wall','y':166,'net':net})]+desk
