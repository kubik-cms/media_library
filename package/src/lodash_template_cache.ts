import { template, TemplateExecutor } from 'lodash'

export class LodashTemplateCache {
  private readonly cache = new Map<string, TemplateExecutor>()

  compile(key: string, html: string): TemplateExecutor {
    let compiled = this.cache.get(key)
    if (!compiled) {
      compiled = template(html)
      this.cache.set(key, compiled)
    }
    return compiled
  }
}