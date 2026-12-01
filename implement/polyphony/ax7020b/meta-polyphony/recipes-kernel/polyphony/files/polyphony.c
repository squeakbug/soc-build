#include <linux/module.h>
#include <linux/platform_device.h>
#include <linux/of.h>
#include <linux/miscdevice.h>
#include <linux/fs.h>
#include <linux/mm.h>
#include <linux/io.h>
#include <linux/uaccess.h>
#include <linux/dma-mapping.h>

#define POLY_IOC_MAGIC 'P'
#define POLY_IOC_GET_BUF _IOR(POLY_IOC_MAGIC, 0, unsigned long)

struct poly_buf_info { unsigned long phys; unsigned long size; };

struct poly_dev {
	struct device *dev;
	void __iomem *regs;
	resource_size_t regs_phys;
	resource_size_t regs_size;
	void *buf;
	dma_addr_t buf_phys;
	size_t buf_size;
	struct miscdevice misc;
};

static int poly_mmap(struct file *file, struct vm_area_struct *vma)
{
	struct poly_dev *p = container_of(file->private_data, struct poly_dev, misc);
	unsigned long off = vma->vm_pgoff << PAGE_SHIFT;
	unsigned long size = vma->vm_end - vma->vm_start;

	if (off == 0) {
		if (size > PAGE_ALIGN(p->regs_size))
			return -EINVAL;
		vma->vm_page_prot = pgprot_noncached(vma->vm_page_prot);
		return io_remap_pfn_range(vma, vma->vm_start,
					  p->regs_phys >> PAGE_SHIFT,
					  size, vma->vm_page_prot);
	}
	if (off == PAGE_ALIGN(p->regs_size))
		return dma_mmap_coherent(p->dev, vma, p->buf, p->buf_phys, size);
	return -EINVAL;
}

static long poly_ioctl(struct file *file, unsigned int cmd, unsigned long arg)
{
	struct poly_dev *p = container_of(file->private_data, struct poly_dev, misc);
	struct poly_buf_info info;

	if (cmd != POLY_IOC_GET_BUF)
		return -ENOTTY;
	info.phys = (unsigned long)p->buf_phys;
	info.size = (unsigned long)p->buf_size;
	if (copy_to_user((void __user *)arg, &info, sizeof(info)))
		return -EFAULT;
	return 0;
}

static const struct file_operations poly_fops = {
	.owner = THIS_MODULE,
	.mmap = poly_mmap,
	.unlocked_ioctl = poly_ioctl,
};

static int poly_probe(struct platform_device *pdev)
{
	struct poly_dev *p;
	struct resource *res;
	int ret;

	p = devm_kzalloc(&pdev->dev, sizeof(*p), GFP_KERNEL);
	if (!p)
		return -ENOMEM;
	p->dev = &pdev->dev;

	res = platform_get_resource(pdev, IORESOURCE_MEM, 0);
	p->regs = devm_ioremap_resource(&pdev->dev, res);
	if (IS_ERR(p->regs))
		return PTR_ERR(p->regs);
	p->regs_phys = res->start;
	p->regs_size = resource_size(res);

	p->buf_size = SZ_64M;
	dma_set_coherent_mask(&pdev->dev, DMA_BIT_MASK(32));
	p->buf = dma_alloc_coherent(&pdev->dev, p->buf_size, &p->buf_phys, GFP_KERNEL);
	if (!p->buf)
		return -ENOMEM;

	p->misc.minor = MISC_DYNAMIC_MINOR;
	p->misc.name = "polyphony";
	p->misc.fops = &poly_fops;
	ret = misc_register(&p->misc);
	if (ret) {
		dma_free_coherent(&pdev->dev, p->buf_size, p->buf, p->buf_phys);
		return ret;
	}
	platform_set_drvdata(pdev, p);
	dev_info(&pdev->dev, "polyphony regs 0x%llx size 0x%llx buf phys 0x%llx\n",
		 (u64)p->regs_phys, (u64)p->regs_size, (u64)p->buf_phys);
	return 0;
}

static void poly_remove(struct platform_device *pdev)
{
	struct poly_dev *p = platform_get_drvdata(pdev);
	misc_deregister(&p->misc);
	dma_free_coherent(&pdev->dev, p->buf_size, p->buf, p->buf_phys);
}

static const struct of_device_id poly_of_match[] = {
	{ .compatible = "polyphony,gpu" },
	{ }
};
MODULE_DEVICE_TABLE(of, poly_of_match);

static struct platform_driver poly_driver = {
	.probe = poly_probe,
	.remove_new = poly_remove,
	.driver = {
		.name = "polyphony",
		.of_match_table = poly_of_match,
	},
};
module_platform_driver(poly_driver);

MODULE_LICENSE("GPL");
MODULE_DESCRIPTION("Polyphony GPU driver");
