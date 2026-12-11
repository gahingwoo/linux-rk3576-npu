#include <stdio.h>
#include <stdint.h>
#include <fcntl.h>
#include <errno.h>
#include <string.h>
#include <sys/ioctl.h>
struct drm_rocket_get_param { uint32_t param; uint32_t reserved; uint64_t value; };
#define DRM_IOCTL_ROCKET_GET_PARAM _IOWR('d', 0x40 + 0x04, struct drm_rocket_get_param)
int main(void){
  int fd=open("/dev/accel/accel0",O_RDWR); if(fd<0){perror("open");return 1;}
  struct { uint32_t p,r; } c[]={{0,0},{1,0},{0,1}};
  int bad=0;
  for(int i=0;i<3;i++){ struct drm_rocket_get_param g; memset(&g,0,sizeof g);
    g.param=c[i].p; g.reserved=c[i].r;
    int r=ioctl(fd,DRM_IOCTL_ROCKET_GET_PARAM,&g);
    printf("param=%u reserved=%u -> ret=%d %s value=%llu\n",c[i].p,c[i].r,r,r?strerror(errno):"",(unsigned long long)g.value);
    if(i==0&&(r||g.value!=2))bad=1; if(i>0&&!(r&&errno==EINVAL))bad=1; }
  puts(bad?"GETPARAM FAIL":"GETPARAM PASS"); return bad;}
